#import "PSMainController.h"
#import "PSStudio.h"
#import "PSModel.h"
#import "PSRuntime.h"
#import "PSTheme.h"
#import "PSArt.h"
#import "PSStageViewController.h"
#import "PSScriptsViewController.h"
#import <QuartzCore/QuartzCore.h>
#import <dispatch/dispatch.h>

@interface PSMainController () <UIActionSheetDelegate, UIAlertViewDelegate>
@property (nonatomic, strong) PSStudio *studio;
@property (nonatomic, strong) UITabBarController *tabs;
@property (nonatomic, strong) PSStageViewController *stageVC;
@property (nonatomic, strong) PSScriptsViewController *scriptsVC;
@property (nonatomic, strong) UISegmentedControl *themeSwitch;
@property (nonatomic, strong) UIBarButtonItem *runItem;
@property (nonatomic, strong) UILabel *toastLabel;
- (void)buildChrome;
- (void)applyTheme;
- (void)updateRunButton;
- (void)themeChanged:(UISegmentedControl *)control;
- (void)toggleRun:(id)sender;
- (void)showMenu;
- (void)showShapeSheet;
- (void)showShapeSheetFromMenu;
- (void)showRename;
- (void)showNewVariable;
- (void)showNewProjectConfirm;
- (void)showDeleteSpriteConfirm;
- (void)showAbout;
- (void)showToast:(NSString *)text;
@end

@implementation PSMainController

- (instancetype)initWithStudio:(PSStudio *)studio
{
    self = [super initWithNavigationBarClass:nil toolbarClass:nil];
    if (self) {
        _studio = studio;
        _stageVC = [[PSStageViewController alloc] initWithStudio:studio];
        _scriptsVC = [[PSScriptsViewController alloc] initWithStudio:studio];
        _stageVC.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Stage"
                                                          image:PSTabIcon(@"stage", [UIColor colorWithWhite:0.55 alpha:1.0])
                                                            tag:0];
        _scriptsVC.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Code"
                                                             image:PSTabIcon(@"code", [UIColor colorWithWhite:0.55 alpha:1.0])
                                                               tag:1];
        _tabs = [[UITabBarController alloc] init];
        _tabs.viewControllers = @[_stageVC, _scriptsVC];
        [self setViewControllers:@[_tabs] animated:NO];
        if ([self.navigationBar respondsToSelector:@selector(setTranslucent:)]) {
            self.navigationBar.translucent = NO;
        }
    }
    return self;
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    self.view.backgroundColor = [PSTheme pageColor];
    [self buildChrome];
    [self applyTheme];

    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self selector:@selector(updateRunButton) name:PSRuntimeStateChangedNotification object:nil];
    [center addObserver:self selector:@selector(applyTheme) name:PSThemeChangedNotification object:nil];
    [center addObserver:self selector:@selector(showRename) name:PSRequestRenameNotification object:nil];
    [center addObserver:self selector:@selector(showShapeSheet) name:PSRequestAddSpriteNotification object:nil];
}

- (void)dealloc
{
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)buildChrome
{
    NSArray *items = @[@"iOS 6", @"Scratch"];
    self.themeSwitch = [[UISegmentedControl alloc] initWithItems:items];
    self.themeSwitch.frame = CGRectMake(0, 0, 150, 29);
    self.themeSwitch.segmentedControlStyle = UISegmentedControlStyleBar;
    if ([self.themeSwitch respondsToSelector:@selector(setTintColor:)]) {
        self.themeSwitch.tintColor = [UIColor whiteColor];
    }
    self.themeSwitch.selectedSegmentIndex = (self.studio.themeStyle == PSThemeStyleScratch) ? 1 : 0;
    [self.themeSwitch addTarget:self action:@selector(themeChanged:) forControlEvents:UIControlEventValueChanged];

    self.tabs.navigationItem.titleView = self.themeSwitch;
    self.tabs.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Menu"
                                                                                 style:UIBarButtonItemStyleBordered
                                                                                target:self
                                                                                action:@selector(showMenu)];
    self.runItem = [[UIBarButtonItem alloc] initWithTitle:@"Run"
                                                   style:UIBarButtonItemStyleBordered
                                                  target:self
                                                  action:@selector(toggleRun:)];
    self.tabs.navigationItem.rightBarButtonItem = self.runItem;
    [self updateRunButton];
}

- (void)applyTheme
{
    [PSTheme applyNavigationBar:self.navigationBar];
    [PSTheme applyTabBar:self.tabs.tabBar items:self.tabs.tabBar.items];
    self.view.backgroundColor = [PSTheme pageColor];
    self.tabs.view.backgroundColor = [PSTheme pageColor];
    if ([self.themeSwitch respondsToSelector:@selector(setTintColor:)]) {
        self.themeSwitch.tintColor = [UIColor whiteColor];
    }
    [self updateRunButton];
}

- (void)updateRunButton
{
    BOOL running = self.studio.runtime.running;
    self.runItem.title = running ? @"Stop" : @"Run";
    if ([self.runItem respondsToSelector:@selector(setTintColor:)]) {
        self.runItem.tintColor = running ? [UIColor colorWithRed:0.85 green:0.16 blue:0.13 alpha:1.0]
                                         : [UIColor colorWithRed:0.20 green:0.62 blue:0.20 alpha:1.0];
    }
}

- (void)themeChanged:(UISegmentedControl *)control
{
    PSThemeStyle style = control.selectedSegmentIndex == 1 ? PSThemeStyleScratch : PSThemeStyleIOS6;
    [self.studio setThemeStyle:style];
    [self applyTheme];
}

- (void)toggleRun:(id)sender
{
    if (self.studio.runtime.running) {
        [self.studio.runtime stop];
        [self showToast:@"Stopped"];
        return;
    }
    if (![self.studio.runtime start]) {
        UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Nothing to run"
                                                        message:@"Add a green flag block and put blocks below it first."
                                                       delegate:nil
                                              cancelButtonTitle:@"OK"
                                              otherButtonTitles:nil];
        [alert show];
    }
}

- (void)showMenu
{
    UIActionSheet *sheet = [[UIActionSheet alloc] initWithTitle:@"Project"
                                                       delegate:self
                                              cancelButtonTitle:@"Cancel"
                                         destructiveButtonTitle:nil
                                              otherButtonTitles:@"New Project",
                                                                @"Rename Project",
                                                                @"Add Sprite",
                                                                @"Delete Sprite",
                                                                @"New Variable",
                                                                @"Save Now",
                                                                @"About",
                                                                nil];
    sheet.tag = 1;
    [sheet showInView:self.view];
}

- (void)showShapeSheetFromMenu
{
    /* The menu sheet is still on screen inside this delegate callback. Let it
       finish its dismissal before presenting the shape sheet. */
    __weak PSMainController *weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [weakSelf showShapeSheet];
    });
}

- (void)showShapeSheet
{
    UIActionSheet *sheet = [[UIActionSheet alloc] initWithTitle:@"Add a Sprite"
                                                       delegate:self
                                              cancelButtonTitle:@"Cancel"
                                         destructiveButtonTitle:nil
                                              otherButtonTitles:@"Cat", @"Ball", @"Star", @"Box", nil];
    sheet.tag = 2;
    [sheet showInView:self.view];
}

- (void)showRename
{
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Rename Project"
                                                    message:nil
                                                   delegate:self
                                          cancelButtonTitle:@"Cancel"
                                          otherButtonTitles:@"Save", nil];
    alert.alertViewStyle = UIAlertViewStylePlainTextInput;
    alert.tag = 101;
    UITextField *field = [alert textFieldAtIndex:0];
    field.text = self.studio.project.name;
    [alert show];
}

- (void)showNewVariable
{
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"New Variable"
                                                    message:@"Give the variable a name."
                                                   delegate:self
                                          cancelButtonTitle:@"Cancel"
                                          otherButtonTitles:@"Create", nil];
    alert.alertViewStyle = UIAlertViewStylePlainTextInput;
    alert.tag = 102;
    [alert show];
}

- (void)showNewProjectConfirm
{
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"New Project"
                                                    message:@"This replaces the current project. The change is saved."
                                                   delegate:self
                                          cancelButtonTitle:@"Cancel"
                                          otherButtonTitles:@"Start New", nil];
    alert.tag = 100;
    [alert show];
}

- (void)showDeleteSpriteConfirm
{
    if (self.studio.project.sprites.count <= 1) {
        UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Keep one sprite"
                                                        message:@"A project needs at least one sprite."
                                                       delegate:nil
                                              cancelButtonTitle:@"OK"
                                              otherButtonTitles:nil];
        [alert show];
        return;
    }
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Delete Sprite"
                                                    message:@"Delete the selected sprite and all of its scripts?"
                                                   delegate:self
                                          cancelButtonTitle:@"Cancel"
                                          otherButtonTitles:@"Delete", nil];
    alert.tag = 103;
    [alert show];
}

- (void)showAbout
{
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Pocket Scratch 6"
                                                    message:@"A native Scratch-style studio for iOS 6.\nMade for the iPhone 3GS on 6.1.6.\n\nUnofficial fan project. Not affiliated with MIT or the Scratch Foundation."
                                                   delegate:nil
                                          cancelButtonTitle:@"OK"
                                          otherButtonTitles:nil];
    alert.tag = 104;
    [alert show];
}

- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex
{
    if (actionSheet.tag == 1) {
        if (buttonIndex == 0) { [self showNewProjectConfirm]; }
        else if (buttonIndex == 1) { [self showRename]; }
        else if (buttonIndex == 2) { [self showShapeSheetFromMenu]; }
        else if (buttonIndex == 3) { [self showDeleteSpriteConfirm]; }
        else if (buttonIndex == 4) { [self showNewVariable]; }
        else if (buttonIndex == 5) {
            if ([self.studio saveNow]) { [self showToast:@"Saved"]; }
            else {
                UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Could not save"
                                                                message:@"Try again after closing some other apps."
                                                               delegate:nil
                                                      cancelButtonTitle:@"OK"
                                                      otherButtonTitles:nil];
                [alert show];
            }
        }
        else if (buttonIndex == 6) { [self showAbout]; }
    } else if (actionSheet.tag == 2) {
        NSArray *shapes = @[@"cat", @"ball", @"star", @"box"];
        NSArray *names = @[@"Cat", @"Ball", @"Star", @"Box"];
        if (buttonIndex >= 0 && buttonIndex < (NSInteger)shapes.count) {
            [self.studio addSpriteWithShape:[shapes objectAtIndex:(NSUInteger)buttonIndex]];
            [self showToast:[NSString stringWithFormat:@"Added %@", [names objectAtIndex:(NSUInteger)buttonIndex]]];
        }
    }
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex
{
    if (alertView.tag == 100) {
        if (buttonIndex == 1) {
            [self.studio replaceWithProject:[PSProject blankProject]];
            [self showToast:@"New project"];
        }
    } else if (alertView.tag == 101) {
        if (buttonIndex == 1) {
            [self.studio renameProject:[[alertView textFieldAtIndex:0] text]];
            [self showToast:@"Renamed"];
        }
    } else if (alertView.tag == 102) {
        if (buttonIndex == 1) {
            NSString *name = [[alertView textFieldAtIndex:0] text];
            NSString *created = [self.studio createVariableNamed:name];
            if (created) {
                [self showToast:[NSString stringWithFormat:@"Variable %@", created]];
            } else {
                UIAlertView *error = [[UIAlertView alloc] initWithTitle:@"Name needed"
                                                                message:@"Type a name for the variable."
                                                               delegate:nil
                                                      cancelButtonTitle:@"OK"
                                                      otherButtonTitles:nil];
                [error show];
            }
        }
    } else if (alertView.tag == 103) {
        if (buttonIndex == 1) {
            if ([self.studio deleteCurrentSprite]) { [self showToast:@"Sprite deleted"]; }
        }
    }
}

- (void)showToast:(NSString *)text
{
    if (self.toastLabel) { [self.toastLabel removeFromSuperview]; }
    CGFloat width = self.view.bounds.size.width;
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(36, self.view.bounds.size.height - 118, width - 72, 34)];
    label.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.88];
    label.textColor = [UIColor whiteColor];
    label.font = [UIFont boldSystemFontOfSize:12];
    label.textAlignment = NSTextAlignmentCenter;
    label.text = text;
    label.layer.cornerRadius = 8;
    label.clipsToBounds = YES;
    label.alpha = 0;
    [self.view addSubview:label];
    self.toastLabel = label;
    [UIView animateWithDuration:0.18 animations:^{ label.alpha = 1.0; }];
    [UIView animateWithDuration:0.3 delay:1.6 options:0 animations:^{ label.alpha = 0.0; } completion:^(BOOL finished) {
        if (self.toastLabel == label) { self.toastLabel = nil; }
        [label removeFromSuperview];
    }];
}

- (BOOL)shouldAutorotate
{
    return NO;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations
{
    return UIInterfaceOrientationMaskPortrait;
}

- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)orientation
{
    return orientation == UIInterfaceOrientationPortrait;
}

@end
