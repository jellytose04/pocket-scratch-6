#import "PSStudio.h"
#import "PSModel.h"
#import "PSRuntime.h"
#import <dispatch/dispatch.h>

NSString * const PSProjectChangedNotification = @"PSProjectChangedNotification";
NSString * const PSThemeChangedNotification = @"PSThemeChangedNotification";
NSString * const PSRequestRenameNotification = @"PSRequestRenameNotification";
NSString * const PSRequestAddSpriteNotification = @"PSRequestAddSpriteNotification";

static NSString *kThemeKey = @"PocketScratch6Theme";

@interface PSStudio ()
@property (nonatomic, strong) NSTimer *saveTimer;
- (NSString *)projectPath;
- (void)scheduleSave;
- (void)saveTimerFired:(NSTimer *)timer;
@end

@implementation PSStudio

+ (instancetype)sharedStudio
{
    static PSStudio *studio = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        studio = [[PSStudio alloc] init];
    });
    return studio;
}

- (id)init
{
    self = [super init];
    if (self) {
        self.runtime = [[PSRuntime alloc] init];
    }
    return self;
}

- (NSString *)projectPath
{
    NSArray *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    NSString *documents = paths.count ? [paths objectAtIndex:0] : NSTemporaryDirectory();
    return [documents stringByAppendingPathComponent:@"PocketScratch6.project"];
}

- (void)load
{
    NSInteger savedTheme = [[NSUserDefaults standardUserDefaults] integerForKey:kThemeKey];
    self.themeStyle = (savedTheme == PSThemeStyleScratch) ? PSThemeStyleScratch : PSThemeStyleIOS6;
    [PSTheme setStyle:self.themeStyle];

    NSString *path = [self projectPath];
    PSProject *loaded = nil;
    if ([[NSFileManager defaultManager] fileExistsAtPath:path]) {
        @try {
            NSData *data = [NSData dataWithContentsOfFile:path];
            if (data) {
                loaded = [NSKeyedUnarchiver unarchiveObjectWithData:data];
            }
        }
        @catch (NSException *exception) {
            loaded = nil;
        }
    }
    if (![loaded isKindOfClass:[PSProject class]]) {
        loaded = [PSProject demoProject];
    }
    [loaded repair];
    self.project = loaded;
    self.runtime.project = self.project;
    /* Write the repaired project back, and create the demo file on first launch. */
    [self saveNow];
}

- (BOOL)saveNow
{
    [self.saveTimer invalidate];
    self.saveTimer = nil;
    if (!self.project) { return NO; }
    NSData *data = nil;
    @try {
        data = [NSKeyedArchiver archivedDataWithRootObject:self.project];
    }
    @catch (NSException *exception) {
        return NO;
    }
    if (!data) { return NO; }
    return [data writeToFile:[self projectPath] atomically:YES];
}

- (void)scheduleSave
{
    [self.saveTimer invalidate];
    self.saveTimer = [NSTimer timerWithTimeInterval:0.5
                                            target:self
                                          selector:@selector(saveTimerFired:)
                                          userInfo:nil
                                           repeats:NO];
    [[NSRunLoop mainRunLoop] addTimer:self.saveTimer forMode:NSRunLoopCommonModes];
}

- (void)saveTimerFired:(NSTimer *)timer
{
    [self saveNow];
}

- (void)markChanged
{
    [[NSNotificationCenter defaultCenter] postNotificationName:PSProjectChangedNotification object:self];
    [self scheduleSave];
}

- (void)selectSpriteAtIndex:(NSInteger)index
{
    if (!self.project) { return; }
    if (index < 0 || index >= (NSInteger)self.project.sprites.count) { return; }
    self.project.currentSpriteIndex = index;
    [self markChanged];
}

- (PSSprite *)addSpriteWithShape:(NSString *)shape
{
    if (!self.project) { return nil; }
    NSInteger number = (NSInteger)self.project.sprites.count + 1;
    NSString *name = [NSString stringWithFormat:@"Sprite %ld", (long)number];
    PSSprite *sprite = [PSSprite spriteWithShape:shape name:name];
    NSInteger count = (NSInteger)self.project.sprites.count;
    sprite.x = (double)((count % 3) - 1) * 70.0;
    sprite.y = -40.0 + (double)(count % 2) * 35.0;
    [self.project.sprites addObject:sprite];
    self.project.currentSpriteIndex = (NSInteger)self.project.sprites.count - 1;
    [self markChanged];
    return sprite;
}

- (BOOL)deleteCurrentSprite
{
    if (!self.project || self.project.sprites.count <= 1) { return NO; }
    [self.runtime stop];
    NSInteger index = self.project.currentSpriteIndex;
    if (index < 0 || index >= (NSInteger)self.project.sprites.count) { index = 0; }
    [self.project.sprites removeObjectAtIndex:(NSUInteger)index];
    if (self.project.currentSpriteIndex >= (NSInteger)self.project.sprites.count) {
        self.project.currentSpriteIndex = (NSInteger)self.project.sprites.count - 1;
    }
    if (self.project.currentSpriteIndex < 0) { self.project.currentSpriteIndex = 0; }
    [self markChanged];
    return YES;
}

- (void)replaceWithProject:(PSProject *)project
{
    [self.runtime stop];
    self.project = project ? project : [PSProject blankProject];
    [self.project repair];
    self.runtime.project = self.project;
    [self markChanged];
}

- (NSString *)createVariableNamed:(NSString *)name
{
    if (!self.project) { return nil; }
    NSString *clean = [name stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (clean.length == 0) { return nil; }
    if (clean.length > 24) { clean = [clean substringToIndex:24]; }
    if ([self.project.vars objectForKey:clean]) { return clean; }
    [self.project.vars setObject:@0 forKey:clean];
    [self markChanged];
    return clean;
}

- (void)renameProject:(NSString *)name
{
    if (!self.project) { return; }
    NSString *clean = [name stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (clean.length == 0) { clean = @"Untitled"; }
    if (clean.length > 32) { clean = [clean substringToIndex:32]; }
    self.project.name = clean;
    [self markChanged];
}

- (void)setThemeStyle:(PSThemeStyle)style
{
    if (style != PSThemeStyleIOS6 && style != PSThemeStyleScratch) { style = PSThemeStyleIOS6; }
    self.themeStyle = style;
    [PSTheme setStyle:style];
    [[NSUserDefaults standardUserDefaults] setInteger:style forKey:kThemeKey];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:PSThemeChangedNotification object:self];
}

@end
