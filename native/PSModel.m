#import "PSModel.h"
#import "PSBlockDefs.h"
#import <CoreFoundation/CoreFoundation.h>
#import <math.h>

static NSString *PSNewSpriteId(void)
{
    CFUUIDRef uuid = CFUUIDCreate(NULL);
    NSString *value = (__bridge_transfer NSString *)CFUUIDCreateString(NULL, uuid);
    CFRelease(uuid);
    return value;
}

@implementation PSBlock

+ (instancetype)blockWithType:(NSString *)type
{
    PSBlock *block = [[self alloc] init];
    block.type = type;
    block.inputs = [NSMutableDictionary dictionary];
    block.branch = [NSMutableArray array];
    block.branch2 = [NSMutableArray array];

    PSBlockDef *def = [PSBlockDef defForType:type];
    for (PSInputDef *input in def.inputs) {
        [block.inputs setObject:(input.defaultValue ? input.defaultValue : @"") forKey:input.key];
    }
    return block;
}

- (NSString *)displayTitle
{
    PSBlockDef *def = [PSBlockDef defForType:self.type];
    if (!def) { return self.type ? self.type : @"Unknown block"; }
    return [def displayTitleForBlock:self];
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:self.type forKey:@"type"];
    [coder encodeObject:self.inputs forKey:@"inputs"];
    [coder encodeObject:self.branch forKey:@"branch"];
    [coder encodeObject:self.branch2 forKey:@"branch2"];
}

- (id)initWithCoder:(NSCoder *)coder
{
    self = [super init];
    if (self) {
        self.type = [coder decodeObjectForKey:@"type"];
        NSDictionary *in = [coder decodeObjectForKey:@"inputs"];
        self.inputs = in ? [NSMutableDictionary dictionaryWithDictionary:in] : [NSMutableDictionary dictionary];
        NSArray *b1 = [coder decodeObjectForKey:@"branch"];
        self.branch = b1 ? [NSMutableArray arrayWithArray:b1] : [NSMutableArray array];
        NSArray *b2 = [coder decodeObjectForKey:@"branch2"];
        self.branch2 = b2 ? [NSMutableArray arrayWithArray:b2] : [NSMutableArray array];
        if (!self.type) { return nil; }
    }
    return self;
}

@end

@implementation PSSprite

+ (instancetype)spriteWithShape:(NSString *)shape name:(NSString *)name
{
    PSSprite *sprite = [[self alloc] init];
    sprite.spriteId = PSNewSpriteId();
    sprite.name = name ? name : @"Sprite";
    sprite.shape = shape ? shape : @"cat";
    sprite.x = 0;
    sprite.y = 0;
    sprite.direction = 90;
    sprite.size = 100;
    sprite.visible = YES;
    sprite.blocks = [NSMutableArray array];
    return sprite;
}

- (double)radius
{
    double r = 28.0 * (self.size / 100.0);
    if (r < 8) { r = 8; }
    if (r > 70) { r = 70; }
    return r;
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:self.spriteId forKey:@"spriteId"];
    [coder encodeObject:self.name forKey:@"name"];
    [coder encodeObject:self.shape forKey:@"shape"];
    [coder encodeDouble:self.x forKey:@"x"];
    [coder encodeDouble:self.y forKey:@"y"];
    [coder encodeDouble:self.direction forKey:@"direction"];
    [coder encodeDouble:self.size forKey:@"size"];
    [coder encodeBool:self.visible forKey:@"visible"];
    [coder encodeObject:self.blocks forKey:@"blocks"];
}

- (id)initWithCoder:(NSCoder *)coder
{
    self = [super init];
    if (self) {
        self.spriteId = [coder decodeObjectForKey:@"spriteId"];
        self.name = [coder decodeObjectForKey:@"name"];
        self.shape = [coder decodeObjectForKey:@"shape"];
        self.x = [coder decodeDoubleForKey:@"x"];
        self.y = [coder decodeDoubleForKey:@"y"];
        self.direction = [coder decodeDoubleForKey:@"direction"];
        self.size = [coder decodeDoubleForKey:@"size"];
        self.visible = [coder decodeBoolForKey:@"visible"];
        NSArray *blocks = [coder decodeObjectForKey:@"blocks"];
        self.blocks = blocks ? [NSMutableArray arrayWithArray:blocks] : [NSMutableArray array];
        if (!self.spriteId || self.spriteId.length == 0) {
            self.spriteId = PSNewSpriteId();
        }
        if (!self.shape) { self.shape = @"cat"; }
        if (!self.name) { self.name = @"Sprite"; }
        if (self.size < 10) { self.size = 100; }
    }
    return self;
}

@end

static NSMutableArray *PSSanitizeBlockList(NSArray *list)
{
    NSMutableArray *clean = [NSMutableArray array];
    if (![list isKindOfClass:[NSArray class]]) { return clean; }
    for (id object in list) {
        if (![object isKindOfClass:[PSBlock class]]) { continue; }
        PSBlock *block = (PSBlock *)object;
        if (![PSBlockDef defForType:block.type]) { continue; }

        NSMutableDictionary *inputs = [NSMutableDictionary dictionary];
        if ([block.inputs isKindOfClass:[NSDictionary class]]) {
            for (id key in block.inputs) {
                if (![key isKindOfClass:[NSString class]]) { continue; }
                id value = [block.inputs objectForKey:key];
                if ([value isKindOfClass:[NSString class]]) {
                    [inputs setObject:value forKey:key];
                } else if ([value isKindOfClass:[NSNumber class]]) {
                    [inputs setObject:[value stringValue] forKey:key];
                }
            }
        }
        block.inputs = inputs;
        block.branch = PSSanitizeBlockList(block.branch);
        block.branch2 = PSSanitizeBlockList(block.branch2);
        [clean addObject:block];
    }
    return clean;
}

@implementation PSProject

- (id)init
{
    self = [super init];
    if (self) {
        self.name = @"Untitled";
        self.sprites = [NSMutableArray array];
        self.vars = [NSMutableDictionary dictionary];
        self.currentSpriteIndex = 0;
    }
    return self;
}

+ (instancetype)blankProject
{
    PSProject *project = [[self alloc] init];
    project.name = @"My Project";
    PSSprite *cat = [PSSprite spriteWithShape:@"cat" name:@"Cat"];
    [project.sprites addObject:cat];
    return project;
}

+ (instancetype)demoProject
{
    PSProject *project = [[self alloc] init];
    project.name = @"Hello, 3GS";
    [project.vars setObject:@0 forKey:@"score"];

    PSSprite *cat = [PSSprite spriteWithShape:@"cat" name:@"Cat"];
    PSBlock *flag = [PSBlock blockWithType:@"whenFlag"];
    PSBlock *forever = [PSBlock blockWithType:@"forever"];
    PSBlock *move = [PSBlock blockWithType:@"move"];
    PSBlock *turn = [PSBlock blockWithType:@"turn"];
    PSBlock *bounce = [PSBlock blockWithType:@"bounce"];
    [move.inputs setObject:@"8" forKey:@"STEPS"];
    [turn.inputs setObject:@"12" forKey:@"DEG"];
    [forever.branch addObjectsFromArray:@[move, turn, bounce]];
    [cat.blocks addObjectsFromArray:@[flag, forever]];
    [project.sprites addObject:cat];

    PSSprite *ball = [PSSprite spriteWithShape:@"ball" name:@"Ball"];
    ball.x = 90;
    ball.y = -40;
    PSBlock *clicked = [PSBlock blockWithType:@"whenClicked"];
    PSBlock *change = [PSBlock blockWithType:@"changeVar"];
    PSBlock *say = [PSBlock blockWithType:@"sayVar"];
    [change.inputs setObject:@"score" forKey:@"VAR"];
    [change.inputs setObject:@"1" forKey:@"VALUE"];
    [say.inputs setObject:@"score" forKey:@"VAR"];
    [ball.blocks addObjectsFromArray:@[clicked, change, say]];
    [project.sprites addObject:ball];

    return project;
}

- (PSSprite *)currentSprite
{
    if (self.sprites.count == 0) { return nil; }
    NSInteger index = self.currentSpriteIndex;
    if (index < 0) { index = 0; }
    if (index >= (NSInteger)self.sprites.count) { index = (NSInteger)self.sprites.count - 1; }
    return [self.sprites objectAtIndex:(NSUInteger)index];
}

- (void)repair
{
    if (![self.name isKindOfClass:[NSString class]] || self.name.length == 0) {
        self.name = @"Untitled";
    }
    if (![self.sprites isKindOfClass:[NSMutableArray class]]) {
        self.sprites = [NSMutableArray array];
    }

    NSMutableArray *validSprites = [NSMutableArray array];
    for (id object in self.sprites) {
        if (![object isKindOfClass:[PSSprite class]]) { continue; }
        PSSprite *sprite = (PSSprite *)object;
        if (![sprite.spriteId isKindOfClass:[NSString class]] || sprite.spriteId.length == 0) {
            sprite.spriteId = PSNewSpriteId();
        }
        if (![sprite.name isKindOfClass:[NSString class]] || sprite.name.length == 0) {
            sprite.name = @"Sprite";
        }
        if (![sprite.shape isKindOfClass:[NSString class]] ||
            ![@[@"cat", @"ball", @"star", @"box"] containsObject:sprite.shape]) {
            sprite.shape = @"cat";
        }
        if (!isfinite(sprite.x)) { sprite.x = 0; }
        if (!isfinite(sprite.y)) { sprite.y = 0; }
        if (!isfinite(sprite.direction)) { sprite.direction = 90; }
        sprite.direction = fmod(sprite.direction, 360.0);
        if (sprite.direction < 0) { sprite.direction += 360.0; }
        if (!isfinite(sprite.size) || sprite.size < 10) { sprite.size = 100; }
        if (sprite.size > 200) { sprite.size = 200; }
        sprite.blocks = PSSanitizeBlockList(sprite.blocks);
        [validSprites addObject:sprite];
    }
    self.sprites = validSprites;
    if (self.sprites.count == 0) {
        [self.sprites addObject:[PSSprite spriteWithShape:@"cat" name:@"Cat"]];
    }

    NSMutableDictionary *validVars = [NSMutableDictionary dictionary];
    if ([self.vars isKindOfClass:[NSDictionary class]]) {
        for (id key in self.vars) {
            if (![key isKindOfClass:[NSString class]]) { continue; }
            id value = [self.vars objectForKey:key];
            double number = 0;
            if ([value isKindOfClass:[NSNumber class]] || [value isKindOfClass:[NSString class]]) {
                number = [value doubleValue];
            }
            if (!isfinite(number)) { number = 0; }
            [validVars setObject:@(number) forKey:key];
        }
    }
    self.vars = validVars;

    if (self.currentSpriteIndex < 0 || self.currentSpriteIndex >= (NSInteger)self.sprites.count) {
        self.currentSpriteIndex = 0;
    }
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:self.name forKey:@"name"];
    [coder encodeObject:self.sprites forKey:@"sprites"];
    [coder encodeObject:self.vars forKey:@"vars"];
    [coder encodeInteger:self.currentSpriteIndex forKey:@"currentSpriteIndex"];
}

- (id)initWithCoder:(NSCoder *)coder
{
    self = [super init];
    if (self) {
        self.name = [coder decodeObjectForKey:@"name"];
        NSArray *sprites = [coder decodeObjectForKey:@"sprites"];
        self.sprites = sprites ? [NSMutableArray arrayWithArray:sprites] : [NSMutableArray array];
        NSDictionary *vars = [coder decodeObjectForKey:@"vars"];
        self.vars = vars ? [NSMutableDictionary dictionaryWithDictionary:vars] : [NSMutableDictionary dictionary];
        self.currentSpriteIndex = [coder decodeIntegerForKey:@"currentSpriteIndex"];
        [self repair];
        if (!self.name) { self.name = @"Untitled"; }
    }
    return self;
}

@end
