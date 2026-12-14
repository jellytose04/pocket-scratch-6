/*
 * Pocket Scratch 6 - jailbreak app wrapper for iOS 6.
 * It displays the local web app in a UIWebView.
 */

#import <UIKit/UIKit.h>

@interface PSAppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) UIWebView *webView;
@end

@implementation PSAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions
{
    CGRect screen = [[UIScreen mainScreen] bounds];
    self.window = [[UIWindow alloc] initWithFrame:screen];
    self.window.backgroundColor = [UIColor blackColor];

    UIViewController *root = [[UIViewController alloc] init];
    root.view.backgroundColor = [UIColor blackColor];

    self.webView = [[UIWebView alloc] initWithFrame:root.view.bounds];
    self.webView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.webView.scalesPageToFit = NO;
    self.webView.opaque = YES;
    self.webView.backgroundColor = [UIColor blackColor];
    self.webView.dataDetectorTypes = UIDataDetectorTypeNone;
    self.webView.scrollView.bounces = NO;
    self.webView.scrollView.backgroundColor = [UIColor blackColor];
    [root.view addSubview:self.webView];

    self.window.rootViewController = root;
    [self.window makeKeyAndVisible];

    if ([[UIApplication sharedApplication] respondsToSelector:@selector(setStatusBarStyle:)]) {
        [[UIApplication sharedApplication] setStatusBarHidden:YES withAnimation:UIStatusBarAnimationNone];
    }

    [self loadWebApp];
    return YES;
}

- (void)loadWebApp
{
    NSBundle *bundle = [NSBundle mainBundle];
    NSURL *url = [bundle URLForResource:@"index" withExtension:@"html"];
    if (!url) {
        url = [bundle URLForResource:@"index" withExtension:@"html" subdirectory:@"Resources"];
    }
    if (!url) {
        NSString *html = @"<!DOCTYPE html><html><head><meta name=\"viewport\" content=\"width=device-width\">"
            "<style>body{background:#2b2b2b;color:#fff;font-family:Helvetica;padding:32px;}"
            "h1{font-size:22px;}code{background:#111;padding:2px 5px;border-radius:4px;}</style></head>"
            "<body><h1>Web files are missing</h1>"
            "<p>Copy <code>index.html</code>, <code>css/</code>, <code>js/</code> and <code>icon.png</code> "
            "into the top level of the app bundle, then launch again.</p></body></html>";
        [self.webView loadHTMLString:html baseURL:nil];
        return;
    }
    [self.webView loadRequest:[NSURLRequest requestWithURL:url]];
}

- (void)flushWebStorage
{
    /* The web app autosaves, but a final flush is cheap insurance when iOS
       sends the app to the background. */
    [self.webView stringByEvaluatingJavaScriptFromString:
        @"try { if (window.PS && PS.App && PS.App.save) { PS.App.save(false); } } catch (e) {}"];
}

- (void)applicationDidEnterBackground:(UIApplication *)application
{
    [self flushWebStorage];
}

- (void)applicationWillTerminate:(UIApplication *)application
{
    [self flushWebStorage];
}

@end

int main(int argc, char *argv[])
{
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([PSAppDelegate class]));
    }
}
