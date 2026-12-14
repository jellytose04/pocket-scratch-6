#import <UIKit/UIKit.h>
#import "PSStudio.h"
#import "PSMainController.h"

@interface PSAppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) PSMainController *mainController;
@end

@implementation PSAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions
{
    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    self.window.backgroundColor = [UIColor blackColor];

    [[UIApplication sharedApplication] setStatusBarStyle:UIStatusBarStyleBlackOpaque];

    [[PSStudio sharedStudio] load];
    self.mainController = [[PSMainController alloc] initWithStudio:[PSStudio sharedStudio]];
    self.window.rootViewController = self.mainController;
    [self.window makeKeyAndVisible];
    return YES;
}

- (void)applicationDidEnterBackground:(UIApplication *)application
{
    [[PSStudio sharedStudio] saveNow];
}

- (void)applicationWillTerminate:(UIApplication *)application
{
    [[PSStudio sharedStudio] saveNow];
}

@end

int main(int argc, char *argv[])
{
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([PSAppDelegate class]));
    }
}
