#import <Foundation/Foundation.h>
#import "PSTheme.h"

@class PSProject;
@class PSRuntime;
@class PSSprite;

extern NSString * const PSProjectChangedNotification;
extern NSString * const PSThemeChangedNotification;
extern NSString * const PSRequestRenameNotification;
extern NSString * const PSRequestAddSpriteNotification;

@interface PSStudio : NSObject

@property (nonatomic, strong) PSProject *project;
@property (nonatomic, strong) PSRuntime *runtime;
@property (nonatomic, assign) PSThemeStyle themeStyle;

+ (instancetype)sharedStudio;

- (void)load;
- (BOOL)saveNow;
- (void)markChanged;

- (void)selectSpriteAtIndex:(NSInteger)index;
- (PSSprite *)addSpriteWithShape:(NSString *)shape;
- (BOOL)deleteCurrentSprite;
- (void)replaceWithProject:(PSProject *)project;
- (NSString *)createVariableNamed:(NSString *)name;
- (void)renameProject:(NSString *)name;
- (void)setThemeStyle:(PSThemeStyle)style;

@end
