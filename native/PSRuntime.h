#import <Foundation/Foundation.h>

@class PSProject;
@class PSSprite;

extern NSString * const PSRuntimeStateChangedNotification;
extern NSString * const PSRuntimeTickNotification;

@interface PSRuntime : NSObject

@property (nonatomic, strong) PSProject *project;
@property (nonatomic, readonly) BOOL running;

- (BOOL)start;
- (void)stop;
- (BOOL)clickSprite:(PSSprite *)sprite;

@end
