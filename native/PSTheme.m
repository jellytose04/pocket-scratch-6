#import "PSTheme.h"

static PSThemeStyle gStyle = PSThemeStyleIOS6;
static UIImage *gPatternImage = nil;
static PSThemeStyle gPatternStyle = -1;

@implementation PSTheme

+ (PSThemeStyle)style { return gStyle; }

+ (void)setStyle:(PSThemeStyle)style
{
    if (style != PSThemeStyleIOS6 && style != PSThemeStyleScratch) { style = PSThemeStyleIOS6; }
    gStyle = style;
}

+ (BOOL)isIOS6 { return gStyle == PSThemeStyleIOS6; }

+ (UIColor *)pageColor
{
    if ([self isIOS6]) { return [UIColor colorWithRed:0.937 green:0.925 blue:0.894 alpha:1.0]; }
    return [UIColor colorWithRed:0.973 green:0.984 blue:1.0 alpha:1.0];
}

+ (UIColor *)stageColor
{
    if ([self isIOS6]) { return [UIColor colorWithRed:1.0 green:0.988 blue:0.945 alpha:1.0]; }
    return [UIColor whiteColor];
}

+ (UIColor *)panelColor
{
    if ([self isIOS6]) { return [UIColor colorWithRed:0.969 green:0.961 blue:0.933 alpha:1.0]; }
    return [UIColor whiteColor];
}

+ (UIColor *)textColor
{
    if ([self isIOS6]) { return [UIColor colorWithWhite:0.12 alpha:1.0]; }
    return [UIColor colorWithRed:0.34 green:0.37 blue:0.46 alpha:1.0];
}

+ (UIColor *)mutedTextColor
{
    if ([self isIOS6]) { return [UIColor colorWithWhite:0.42 alpha:1.0]; }
    return [UIColor colorWithRed:0.54 green:0.58 blue:0.66 alpha:1.0];
}

+ (UIColor *)accentColor
{
    if ([self isIOS6]) { return [UIColor colorWithRed:0.19 green:0.43 blue:0.82 alpha:1.0]; }
    return [UIColor colorWithRed:0.30 green:0.59 blue:1.0 alpha:1.0];
}

+ (UIColor *)categoryColor:(PSBlockCategory)category
{
    switch (category) {
        case PSBlockCategoryEvents:
            return [UIColor colorWithRed:0.95 green:0.63 blue:0.24 alpha:1.0];
        case PSBlockCategoryMotion:
            return [UIColor colorWithRed:0.30 green:0.59 blue:1.0 alpha:1.0];
        case PSBlockCategoryLooks:
            return [UIColor colorWithRed:0.60 green:0.40 blue:1.0 alpha:1.0];
        case PSBlockCategoryControl:
            return [UIColor colorWithRed:1.0 green:0.67 blue:0.10 alpha:1.0];
        case PSBlockCategoryVariables:
            return [UIColor colorWithRed:1.0 green:0.40 blue:0.10 alpha:1.0];
        case PSBlockCategorySound:
            return [UIColor colorWithRed:0.81 green:0.39 blue:0.81 alpha:1.0];
    }
    return [UIColor grayColor];
}

+ (UIColor *)categoryBorderColor:(PSBlockCategory)category
{
    UIColor *base = [self categoryColor:category];
    CGFloat r, g, b, a;
    if ([base getRed:&r green:&g blue:&b alpha:&a]) {
        return [UIColor colorWithRed:MAX(0.0, r * 0.72) green:MAX(0.0, g * 0.72) blue:MAX(0.0, b * 0.72) alpha:1.0];
    }
    return [UIColor darkGrayColor];
}

+ (UIColor *)blockTextColor { return [UIColor whiteColor]; }

+ (UIFont *)blockFont { return [UIFont boldSystemFontOfSize:13.0]; }

+ (UIImage *)solidImageWithColor:(UIColor *)color
{
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(1, 1), YES, 0);
    CGContextRef context = UIGraphicsGetCurrentContext();
    CGContextSetFillColorWithColor(context, color.CGColor);
    CGContextFillRect(context, CGRectMake(0, 0, 1, 1));
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}

+ (UIImage *)patternImage
{
    if (gPatternImage && gPatternStyle == gStyle) { return gPatternImage; }
    gPatternStyle = gStyle;

    CGSize size = CGSizeMake(32, 32);
    UIGraphicsBeginImageContextWithOptions(size, YES, 0);
    CGContextRef context = UIGraphicsGetCurrentContext();

    if ([self isIOS6]) {
        CGContextSetFillColorWithColor(context, [UIColor colorWithRed:0.937 green:0.925 blue:0.894 alpha:1.0].CGColor);
        CGContextFillRect(context, CGRectMake(0, 0, size.width, size.height));
        CGContextSetStrokeColorWithColor(context, [UIColor colorWithRed:0.90 green:0.89 blue:0.85 alpha:1.0].CGColor);
        CGContextSetLineWidth(context, 1);
        NSUInteger i;
        for (i = 0; i < 32; i += 4) {
            CGContextMoveToPoint(context, i, 0);
            CGContextAddLineToPoint(context, i, 32);
            CGContextMoveToPoint(context, 0, i);
            CGContextAddLineToPoint(context, 32, i);
        }
        CGContextStrokePath(context);
        CGContextSetStrokeColorWithColor(context, [UIColor colorWithWhite:1.0 alpha:0.28].CGColor);
        for (i = 2; i < 32; i += 4) {
            CGContextMoveToPoint(context, i, 0);
            CGContextAddLineToPoint(context, i, 32);
            CGContextMoveToPoint(context, 0, i);
            CGContextAddLineToPoint(context, 32, i);
        }
        CGContextStrokePath(context);
    } else {
        CGContextSetFillColorWithColor(context, [UIColor whiteColor].CGColor);
        CGContextFillRect(context, CGRectMake(0, 0, size.width, size.height));
        CGContextSetFillColorWithColor(context, [UIColor colorWithRed:0.89 green:0.92 blue:0.97 alpha:1.0].CGColor);
        CGContextFillEllipseInRect(context, CGRectMake(2, 2, 1.6, 1.6));
        CGContextFillEllipseInRect(context, CGRectMake(18, 18, 1.6, 1.6));
    }

    gPatternImage = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return gPatternImage;
}

+ (void)applyNavigationBar:(UINavigationBar *)bar
{
    if (!bar) { return; }
    if ([self isIOS6]) {
        bar.barStyle = UIBarStyleDefault;
        if ([bar respondsToSelector:@selector(setTranslucent:)]) { bar.translucent = NO; }
        bar.tintColor = nil;
        [bar setBackgroundImage:nil forBarMetrics:UIBarMetricsDefault];
        [bar setTitleTextAttributes:@{
            UITextAttributeTextColor: [UIColor whiteColor],
            UITextAttributeTextShadowColor: [UIColor colorWithWhite:0 alpha:0.55],
            UITextAttributeTextShadowOffset: [NSValue valueWithUIOffset:UIOffsetMake(0, -1)],
            UITextAttributeFont: [UIFont boldSystemFontOfSize:17]
        }];
    } else {
        bar.barStyle = UIBarStyleBlack;
        if ([bar respondsToSelector:@selector(setTranslucent:)]) { bar.translucent = NO; }
        bar.tintColor = [UIColor whiteColor];
        [bar setBackgroundImage:[self solidImageWithColor:[UIColor colorWithRed:0.30 green:0.59 blue:1.0 alpha:1.0]]
                 forBarMetrics:UIBarMetricsDefault];
        [bar setTitleTextAttributes:@{
            UITextAttributeTextColor: [UIColor whiteColor],
            UITextAttributeFont: [UIFont boldSystemFontOfSize:17]
        }];
    }
}

+ (void)applyTabBar:(UITabBar *)bar items:(NSArray *)items
{
    if (!bar) { return; }
    UIColor *normal;
    UIColor *selected;
    if ([self isIOS6]) {
        bar.barStyle = UIBarStyleBlack;
        if ([bar respondsToSelector:@selector(setTranslucent:)]) { bar.translucent = NO; }
        [bar setBackgroundImage:nil];
        [bar setSelectionIndicatorImage:nil];
        normal = [UIColor colorWithWhite:0.66 alpha:1.0];
        selected = [UIColor whiteColor];
    } else {
        bar.barStyle = UIBarStyleDefault;
        if ([bar respondsToSelector:@selector(setTranslucent:)]) { bar.translucent = NO; }
        [bar setBackgroundImage:[self solidImageWithColor:[UIColor whiteColor]]];
        [bar setSelectionIndicatorImage:[self solidImageWithColor:[UIColor colorWithRed:0.90 green:0.95 blue:1.0 alpha:1.0]]];
        normal = [UIColor colorWithRed:0.54 green:0.58 blue:0.66 alpha:1.0];
        selected = [UIColor colorWithRed:0.30 green:0.59 blue:1.0 alpha:1.0];
    }
    NSDictionary *normalAttrs = @{UITextAttributeTextColor: normal,
                                  UITextAttributeFont: [UIFont boldSystemFontOfSize:10]};
    NSDictionary *selectedAttrs = @{UITextAttributeTextColor: selected,
                                    UITextAttributeFont: [UIFont boldSystemFontOfSize:10]};
    for (UITabBarItem *item in items) {
        [item setTitleTextAttributes:normalAttrs forState:UIControlStateNormal];
        [item setTitleTextAttributes:selectedAttrs forState:UIControlStateSelected];
    }
}

+ (void)applyToolbar:(UIToolbar *)toolbar
{
    if (!toolbar) { return; }
    if ([self isIOS6]) {
        toolbar.barStyle = UIBarStyleDefault;
        if ([toolbar respondsToSelector:@selector(setTranslucent:)]) { toolbar.translucent = NO; }
        toolbar.tintColor = nil;
        [toolbar setBackgroundImage:nil forToolbarPosition:UIToolbarPositionAny barMetrics:UIBarMetricsDefault];
    } else {
        toolbar.barStyle = UIBarStyleDefault;
        if ([toolbar respondsToSelector:@selector(setTranslucent:)]) { toolbar.translucent = NO; }
        toolbar.tintColor = [self accentColor];
        [toolbar setBackgroundImage:[self solidImageWithColor:[UIColor whiteColor]]
                forToolbarPosition:UIToolbarPositionAny
                       barMetrics:UIBarMetricsDefault];
    }
}

@end
