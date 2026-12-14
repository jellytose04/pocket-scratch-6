#import "PSRuntime.h"
#import "PSModel.h"
#import "PSBlockDefs.h"
#import <AudioToolbox/AudioToolbox.h>
#import <math.h>

NSString * const PSRuntimeStateChangedNotification = @"PSRuntimeStateChangedNotification";
NSString * const PSRuntimeTickNotification = @"PSRuntimeTickNotification";

static double PSRadians(double degrees)
{
    return degrees * M_PI / 180.0;
}

static double PSNormalizeDirection(double degrees)
{
    double value = fmod(degrees, 360.0);
    if (value < 0) { value += 360.0; }
    return value;
}

static NSString *PSNumberText(double value)
{
    if (fabs(value - round(value)) < 0.000001) {
        return [NSString stringWithFormat:@"%ld", (long)round(value)];
    }
    return [NSString stringWithFormat:@"%.2f", value];
}

@interface PSFrame : NSObject
@property (nonatomic, strong) NSMutableArray *blocks;
@property (nonatomic, assign) NSUInteger index;
@property (nonatomic, strong) PSBlock *loopBlock;
@property (nonatomic, assign) NSInteger remaining;
@property (nonatomic, assign) BOOL forever;
@end

@implementation PSFrame
@end

@interface PSThread : NSObject
@property (nonatomic, strong) PSSprite *sprite;
@property (nonatomic, strong) PSBlock *root;
@property (nonatomic, strong) PSProject *project;
@property (nonatomic, strong) NSMutableArray *frames;
@property (nonatomic, assign) NSTimeInterval waitUntil;
@property (nonatomic, assign) BOOL finished;
@property (nonatomic, assign) BOOL stopAllRequested;
- (id)initWithProject:(PSProject *)project sprite:(PSSprite *)sprite root:(PSBlock *)root blocks:(NSArray *)blocks;
- (void)stepAtTime:(NSTimeInterval)now;
@end

@implementation PSThread

- (id)initWithProject:(PSProject *)project sprite:(PSSprite *)sprite root:(PSBlock *)root blocks:(NSArray *)blocks
{
    self = [super init];
    if (self) {
        self.project = project;
        self.sprite = sprite;
        self.root = root;
        PSFrame *frame = [[PSFrame alloc] init];
        frame.blocks = [NSMutableArray arrayWithArray:blocks ? blocks : @[]];
        frame.index = 0;
        frame.remaining = 1;
        self.frames = [NSMutableArray arrayWithObject:frame];
        self.waitUntil = 0;
    }
    return self;
}

- (double)numberFor:(NSString *)key block:(PSBlock *)block
{
    NSString *text = [block.inputs objectForKey:key];
    return text ? [text doubleValue] : 0;
}

- (NSString *)textFor:(NSString *)key block:(PSBlock *)block
{
    NSString *text = [block.inputs objectForKey:key];
    return text ? text : @"";
}

- (double)variableNumber:(NSString *)name
{
    id value = [self.project.vars objectForKey:name];
    if ([value isKindOfClass:[NSNumber class]]) { return [value doubleValue]; }
    if ([value isKindOfClass:[NSString class]]) { return [value doubleValue]; }
    return 0;
}

- (NSString *)variableText:(NSString *)name
{
    id value = [self.project.vars objectForKey:name];
    if ([value isKindOfClass:[NSNumber class]]) { return PSNumberText([value doubleValue]); }
    if ([value isKindOfClass:[NSString class]]) { return value; }
    return @"0";
}

- (void)setVariable:(NSString *)name value:(double)value
{
    if (!name || name.length == 0) { return; }
    [self.project.vars setObject:@(value) forKey:name];
}

- (BOOL)conditionFor:(PSBlock *)block
{
    NSString *name = [self textFor:@"VAR" block:block];
    NSString *op = [self textFor:@"OP" block:block];
    double left = [self variableNumber:name];
    double right = [self numberFor:@"VALUE" block:block];
    if ([op isEqualToString:@"<"]) { return left < right; }
    if ([op isEqualToString:@"="]) { return fabs(left - right) < 0.000001; }
    return left > right;
}

- (void)runBlock:(PSBlock *)block now:(NSTimeInterval)now
{
    NSString *type = block.type;
    if ([type isEqualToString:@"move"]) {
        double steps = [self numberFor:@"STEPS" block:block];
        double dir = PSRadians(self.sprite.direction);
        self.sprite.x += sin(dir) * steps;
        self.sprite.y += cos(dir) * steps;
    } else if ([type isEqualToString:@"turn"]) {
        self.sprite.direction = PSNormalizeDirection(self.sprite.direction + [self numberFor:@"DEG" block:block]);
    } else if ([type isEqualToString:@"point"]) {
        self.sprite.direction = PSNormalizeDirection([self numberFor:@"DIR" block:block]);
    } else if ([type isEqualToString:@"goto"]) {
        self.sprite.x = [self numberFor:@"X" block:block];
        self.sprite.y = [self numberFor:@"Y" block:block];
    } else if ([type isEqualToString:@"changeX"]) {
        self.sprite.x += [self numberFor:@"VALUE" block:block];
    } else if ([type isEqualToString:@"setX"]) {
        self.sprite.x = [self numberFor:@"VALUE" block:block];
    } else if ([type isEqualToString:@"changeY"]) {
        self.sprite.y += [self numberFor:@"VALUE" block:block];
    } else if ([type isEqualToString:@"setY"]) {
        self.sprite.y = [self numberFor:@"VALUE" block:block];
    } else if ([type isEqualToString:@"bounce"]) {
        double r = [self.sprite radius];
        double minX = -240.0 + r;
        double maxX = 240.0 - r;
        double minY = -180.0 + r;
        double maxY = 180.0 - r;
        BOOL hitX = NO;
        BOOL hitY = NO;
        if (self.sprite.x < minX) { self.sprite.x = minX; hitX = YES; }
        if (self.sprite.x > maxX) { self.sprite.x = maxX; hitX = YES; }
        if (self.sprite.y < minY) { self.sprite.y = minY; hitY = YES; }
        if (self.sprite.y > maxY) { self.sprite.y = maxY; hitY = YES; }
        if (hitX || hitY) {
            double dir = PSRadians(self.sprite.direction);
            double vx = sin(dir);
            double vy = cos(dir);
            if (hitX) { vx = -vx; }
            if (hitY) { vy = -vy; }
            self.sprite.direction = PSNormalizeDirection(atan2(vx, vy) * 180.0 / M_PI);
        }
    } else if ([type isEqualToString:@"say"] || [type isEqualToString:@"think"]) {
        self.sprite.sayText = [self textFor:@"MESSAGE" block:block];
        self.sprite.sayIsThink = [type isEqualToString:@"think"];
    } else if ([type isEqualToString:@"sayVar"]) {
        self.sprite.sayText = [self variableText:[self textFor:@"VAR" block:block]];
        self.sprite.sayIsThink = NO;
    } else if ([type isEqualToString:@"show"]) {
        self.sprite.visible = YES;
    } else if ([type isEqualToString:@"hide"]) {
        self.sprite.visible = NO;
    } else if ([type isEqualToString:@"setSize"]) {
        double size = [self numberFor:@"SIZE" block:block];
        if (size < 10) { size = 10; }
        if (size > 200) { size = 200; }
        self.sprite.size = size;
    } else if ([type isEqualToString:@"setVar"]) {
        [self setVariable:[self textFor:@"VAR" block:block] value:[self numberFor:@"VALUE" block:block]];
    } else if ([type isEqualToString:@"changeVar"]) {
        NSString *name = [self textFor:@"VAR" block:block];
        [self setVariable:name value:[self variableNumber:name] + [self numberFor:@"VALUE" block:block]];
    } else if ([type isEqualToString:@"beep"]) {
        AudioServicesPlaySystemSound(1104);
    } else if ([type isEqualToString:@"pop"]) {
        AudioServicesPlaySystemSound(1105);
    } else if ([type isEqualToString:@"stopScript"]) {
        self.finished = YES;
    } else if ([type isEqualToString:@"stopAll"]) {
        self.stopAllRequested = YES;
        self.finished = YES;
    }
}

- (void)stepAtTime:(NSTimeInterval)now
{
    if (self.finished || self.waitUntil > now) { return; }
    NSInteger budget = 250;
    while (budget-- > 0 && !self.finished) {
        if (self.waitUntil > now) { return; }

        PSFrame *frame = [self.frames lastObject];
        if (!frame) {
            self.finished = YES;
            return;
        }
        if (frame.index >= frame.blocks.count) {
            if (frame.loopBlock) {
                if (frame.forever) {
                    frame.index = 0;
                    return;
                }
                if (frame.remaining > 1) {
                    frame.remaining -= 1;
                    frame.index = 0;
                    return;
                }
            }
            [self.frames removeLastObject];
            continue;
        }

        PSBlock *block = [frame.blocks objectAtIndex:frame.index];
        frame.index += 1;
        PSBlockDef *def = [PSBlockDef defForType:block.type];
        if (!def) { continue; }

        if (def.shape == PSBlockShapeHat) {
            continue;
        }

        if ([block.type isEqualToString:@"wait"]) {
            double secs = [self numberFor:@"SECS" block:block];
            if (secs < 0) { secs = 0; }
            if (secs == 0) { secs = 1.0 / 60.0; }
            self.waitUntil = now + secs;
            return;
        }

        if ([block.type isEqualToString:@"repeat"]) {
            double times = [self numberFor:@"TIMES" block:block];
            NSInteger count = (NSInteger)floor(times);
            if (count > 0) {
                PSFrame *child = [[PSFrame alloc] init];
                child.blocks = block.branch;
                child.index = 0;
                child.loopBlock = block;
                child.remaining = count;
                [self.frames addObject:child];
                return;
            }
            continue;
        }

        if ([block.type isEqualToString:@"forever"]) {
            PSFrame *child = [[PSFrame alloc] init];
            child.blocks = block.branch;
            child.index = 0;
            child.loopBlock = block;
            child.forever = YES;
            [self.frames addObject:child];
            return;
        }

        if ([block.type isEqualToString:@"if"] || [block.type isEqualToString:@"ifElse"]) {
            BOOL yes = [self conditionFor:block];
            NSMutableArray *branch = yes ? block.branch : block.branch2;
            if (yes || [block.type isEqualToString:@"ifElse"]) {
                PSFrame *child = [[PSFrame alloc] init];
                child.blocks = branch;
                child.index = 0;
                child.remaining = 1;
                [self.frames addObject:child];
                return;
            }
            continue;
        }

        [self runBlock:block now:now];
    }
}

@end

@interface PSRuntime ()
@property (nonatomic, assign) BOOL running;
@property (nonatomic, strong) NSMutableArray *threads;
@property (nonatomic, strong) NSTimer *timer;
- (void)startTimer;
- (void)timerFired:(NSTimer *)timer;
- (BOOL)dispatchHat:(NSString *)hatType sprite:(PSSprite *)sprite;
@end

@implementation PSRuntime

- (id)init
{
    self = [super init];
    if (self) {
        self.threads = [NSMutableArray array];
    }
    return self;
}

- (void)dealloc
{
    [self.timer invalidate];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)startTimer
{
    if (self.timer) { return; }
    self.timer = [NSTimer timerWithTimeInterval:1.0 / 30.0
                                         target:self
                                       selector:@selector(timerFired:)
                                       userInfo:nil
                                        repeats:YES];
    [[NSRunLoop mainRunLoop] addTimer:self.timer forMode:NSRunLoopCommonModes];
}

- (BOOL)start
{
    [self stop];
    self.running = YES;
    BOOL added = [self dispatchHat:@"whenFlag" sprite:nil];
    if (!added) {
        self.running = NO;
        [[NSNotificationCenter defaultCenter] postNotificationName:PSRuntimeStateChangedNotification object:self];
        return NO;
    }
    [self startTimer];
    [[NSNotificationCenter defaultCenter] postNotificationName:PSRuntimeStateChangedNotification object:self];
    return YES;
}

- (void)stop
{
    BOOL wasRunning = self.running;
    self.running = NO;
    [self.timer invalidate];
    self.timer = nil;
    [self.threads removeAllObjects];
    if (wasRunning) {
        [[NSNotificationCenter defaultCenter] postNotificationName:PSRuntimeStateChangedNotification object:self];
    }
}

- (BOOL)clickSprite:(PSSprite *)sprite
{
    if (!sprite || !sprite.visible) { return NO; }
    BOOL added = [self dispatchHat:@"whenClicked" sprite:sprite];
    if (added) {
        if (!self.running) {
            self.running = YES;
            [[NSNotificationCenter defaultCenter] postNotificationName:PSRuntimeStateChangedNotification object:self];
        }
        [self startTimer];
    }
    return added;
}

- (BOOL)dispatchHat:(NSString *)hatType sprite:(PSSprite *)onlySprite
{
    if (!self.project) { return NO; }
    BOOL added = NO;
    for (id spriteObject in self.project.sprites) {
        if (![spriteObject isKindOfClass:[PSSprite class]]) { continue; }
        PSSprite *sprite = (PSSprite *)spriteObject;
        if (onlySprite && sprite != onlySprite) { continue; }
        NSArray *blocks = [sprite.blocks copy];
        NSUInteger i;
        for (i = 0; i < blocks.count; i++) {
            PSBlock *block = [blocks objectAtIndex:i];
            if (![block isKindOfClass:[PSBlock class]]) { continue; }
            if (![block.type isEqualToString:hatType]) { continue; }

            NSMutableArray *script = [NSMutableArray array];
            NSUInteger j = i + 1;
            while (j < blocks.count) {
                id nextObject = [blocks objectAtIndex:j];
                if (![nextObject isKindOfClass:[PSBlock class]]) {
                    j += 1;
                    continue;
                }
                PSBlock *next = (PSBlock *)nextObject;
                PSBlockDef *nextDef = [PSBlockDef defForType:next.type];
                if (nextDef && nextDef.shape == PSBlockShapeHat) { break; }
                [script addObject:next];
                j += 1;
            }
            if (script.count == 0) { continue; }

            NSMutableArray *keep = [NSMutableArray array];
            for (PSThread *thread in self.threads) {
                if (thread.sprite == sprite && thread.root == block) { continue; }
                [keep addObject:thread];
            }
            self.threads = keep;

            PSThread *thread = [[PSThread alloc] initWithProject:self.project sprite:sprite root:block blocks:script];
            [self.threads addObject:thread];
            added = YES;
        }
    }
    return added;
}

- (void)timerFired:(NSTimer *)timer
{
    if (!self.running) { [timer invalidate]; self.timer = nil; return; }
    NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];

    for (PSThread *thread in [self.threads copy]) {
        [thread stepAtTime:now];
        if (thread.stopAllRequested) {
            [self stop];
            return;
        }
    }

    NSMutableArray *live = [NSMutableArray array];
    for (PSThread *thread in self.threads) {
        if (!thread.finished) { [live addObject:thread]; }
    }
    self.threads = live;

    if (self.threads.count == 0) {
        [self.timer invalidate];
        self.timer = nil;
        self.running = NO;
        [[NSNotificationCenter defaultCenter] postNotificationName:PSRuntimeStateChangedNotification object:self];
    }

    [[NSNotificationCenter defaultCenter] postNotificationName:PSRuntimeTickNotification object:self];
}

@end
