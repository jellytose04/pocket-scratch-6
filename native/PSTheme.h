#import <UIKit/UIKit.h>
#import "PSBlockDefs.h"

typedef NS_ENUM(NSInteger, PSThemeStyle) {
    PSThemeStyleIOS6 = 0,
    PSThemeStyleScratch = 1
};

@interface PSTheme : NSObject

+ (PSThemeStyle)style;
+ (void)setStyle:(PSThemeStyle)style;
+ (BOOL)isIOS6;

+ (UIColor *)pageColor;
+ (UIColor *)stageColor;
+ (UIColor *)panelColor;
+ (UIColor *)textColor;
+ (UIColor *)mutedTextColor;
+ (UIColor *)accentColor;

+ (UIColor *)categoryColor:(PSBlockCategory)category;
+ (UIColor *)categoryBorderColor:(PSBlockCategory)category;
+ (UIColor *)blockTextColor;
+ (UIFont *)blockFont;

+ (UIImage *)patternImage;
+ (UIImage *)solidImageWithColor:(UIColor *)color;

+ (void)applyNavigationBar:(UINavigationBar *)bar;
+ (void)applyTabBar:(UITabBar *)bar items:(NSArray *)items;
+ (void)applyToolbar:(UIToolbar *)toolbar;

@end
