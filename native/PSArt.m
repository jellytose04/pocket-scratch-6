#import "PSArt.h"
#import <math.h>

static void PSFillEllipse(CGContextRef ctx, CGRect rect, UIColor *color)
{
    CGContextSetFillColorWithColor(ctx, color.CGColor);
    CGContextFillEllipseInRect(ctx, rect);
}

static void PSStrokeEllipse(CGContextRef ctx, CGRect rect, UIColor *color, CGFloat width)
{
    CGContextSetStrokeColorWithColor(ctx, color.CGColor);
    CGContextSetLineWidth(ctx, width);
    CGContextStrokeEllipseInRect(ctx, rect);
}

static void PSDrawCat(CGContextRef ctx, BOOL glossy)
{
    UIColor *orange = [UIColor colorWithRed:0.95 green:0.63 blue:0.24 alpha:1.0];
    UIColor *dark = [UIColor colorWithRed:0.74 green:0.42 blue:0.13 alpha:1.0];
    UIColor *pink = [UIColor colorWithRed:0.96 green:0.65 blue:0.66 alpha:1.0];

    /* Tail. */
    CGContextSetStrokeColorWithColor(ctx, orange.CGColor);
    CGContextSetLineWidth(ctx, 7);
    CGContextSetLineCap(ctx, kCGLineCapRound);
    CGContextMoveToPoint(ctx, -26, 8);
    CGContextAddCurveToPoint(ctx, -34, -2, -27, -16, -18, -10);
    CGContextStrokePath(ctx);

    /* Body. */
    PSFillEllipse(ctx, CGRectMake(-22, -8, 31, 27), orange);
    PSStrokeEllipse(ctx, CGRectMake(-22, -8, 31, 27), dark, 1.5);

    /* Ears. */
    CGContextSetFillColorWithColor(ctx, orange.CGColor);
    CGContextMoveToPoint(ctx, -2, -8);
    CGContextAddLineToPoint(ctx, 4, -9);
    CGContextAddLineToPoint(ctx, 1, -21);
    CGContextClosePath(ctx);
    CGContextFillPath(ctx);
    CGContextMoveToPoint(ctx, 14, -9);
    CGContextAddLineToPoint(ctx, 21, -7);
    CGContextAddLineToPoint(ctx, 21, -20);
    CGContextClosePath(ctx);
    CGContextFillPath(ctx);

    CGContextSetFillColorWithColor(ctx, pink.CGColor);
    CGContextMoveToPoint(ctx, 2, -10);
    CGContextAddLineToPoint(ctx, 4, -10);
    CGContextAddLineToPoint(ctx, 2.5, -16);
    CGContextClosePath(ctx);
    CGContextFillPath(ctx);
    CGContextMoveToPoint(ctx, 17, -10);
    CGContextAddLineToPoint(ctx, 19, -10);
    CGContextAddLineToPoint(ctx, 19.5, -16);
    CGContextClosePath(ctx);
    CGContextFillPath(ctx);

    /* Head. */
    PSFillEllipse(ctx, CGRectMake(-2, -12, 28, 27), orange);
    PSStrokeEllipse(ctx, CGRectMake(-2, -12, 28, 27), dark, 1.5);

    /* Eyes. */
    PSFillEllipse(ctx, CGRectMake(5, -5, 6, 9), [UIColor whiteColor]);
    PSFillEllipse(ctx, CGRectMake(16, -5, 6, 9), [UIColor whiteColor]);
    CGContextSetFillColorWithColor(ctx, [UIColor colorWithWhite:0.12 alpha:1.0].CGColor);
    CGContextFillEllipseInRect(ctx, CGRectMake(7.5, -2, 2.8, 5.5));
    CGContextFillEllipseInRect(ctx, CGRectMake(18.5, -2, 2.8, 5.5));

    /* Nose and mouth. */
    CGContextSetFillColorWithColor(ctx, pink.CGColor);
    CGContextMoveToPoint(ctx, 11.5, 6);
    CGContextAddLineToPoint(ctx, 15.5, 6);
    CGContextAddLineToPoint(ctx, 13.5, 8.5);
    CGContextClosePath(ctx);
    CGContextFillPath(ctx);
    CGContextSetStrokeColorWithColor(ctx, dark.CGColor);
    CGContextSetLineWidth(ctx, 1.2);
    CGContextMoveToPoint(ctx, 13.5, 8.5);
    CGContextAddLineToPoint(ctx, 13.5, 11);
    CGContextMoveToPoint(ctx, 13.5, 11);
    CGContextAddCurveToPoint(ctx, 10, 12, 9, 9, 8.5, 8);
    CGContextMoveToPoint(ctx, 13.5, 11);
    CGContextAddCurveToPoint(ctx, 17, 12, 18, 9, 18.5, 8);
    CGContextStrokePath(ctx);

    /* Whiskers. */
    CGContextSetStrokeColorWithColor(ctx, dark.CGColor);
    CGContextSetLineWidth(ctx, 0.9);
    CGContextMoveToPoint(ctx, 17, 7);
    CGContextAddLineToPoint(ctx, 29, 5);
    CGContextMoveToPoint(ctx, 18, 9);
    CGContextAddLineToPoint(ctx, 30, 11);
    CGContextStrokePath(ctx);

    /* Glossy highlight for the iOS 6 skin. */
    if (glossy) {
        CGContextSetFillColorWithColor(ctx, [UIColor colorWithWhite:1 alpha:0.22].CGColor);
        CGContextFillEllipseInRect(ctx, CGRectMake(2, -9, 16, 7));
    }
}

static void PSDrawBall(CGContextRef ctx, BOOL glossy)
{
    UIColor *red = [UIColor colorWithRed:0.95 green:0.32 blue:0.25 alpha:1.0];
    UIColor *dark = [UIColor colorWithRed:0.68 green:0.16 blue:0.12 alpha:1.0];
    PSFillEllipse(ctx, CGRectMake(-18, -18, 36, 36), red);
    PSStrokeEllipse(ctx, CGRectMake(-18, -18, 36, 36), dark, 1.5);
    CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithWhite:1 alpha:0.75].CGColor);
    CGContextSetLineWidth(ctx, 1.5);
    CGContextMoveToPoint(ctx, -15, 3);
    CGContextAddCurveToPoint(ctx, -6, 10, 6, 10, 15, 3);
    CGContextStrokePath(ctx);
    if (glossy) {
        CGContextSetFillColorWithColor(ctx, [UIColor colorWithWhite:1 alpha:0.35].CGColor);
        CGContextFillEllipseInRect(ctx, CGRectMake(-11, -14, 12, 7));
    }
}

static void PSDrawStar(CGContextRef ctx, BOOL glossy)
{
    UIColor *yellow = [UIColor colorWithRed:0.98 green:0.80 blue:0.20 alpha:1.0];
    UIColor *dark = [UIColor colorWithRed:0.76 green:0.54 blue:0.08 alpha:1.0];
    CGPoint center = CGPointMake(0, 0);
    CGFloat outer = 21;
    CGFloat inner = 9;
    CGMutablePathRef path = CGPathCreateMutable();
    NSUInteger i;
    for (i = 0; i < 10; i++) {
        CGFloat radius = (i % 2 == 0) ? outer : inner;
        CGFloat angle = -M_PI_2 + (CGFloat)i * M_PI / 5.0;
        CGPoint p = CGPointMake(center.x + cos(angle) * radius, center.y + sin(angle) * radius);
        if (i == 0) { CGPathMoveToPoint(path, NULL, p.x, p.y); }
        else { CGPathAddLineToPoint(path, NULL, p.x, p.y); }
    }
    CGPathCloseSubpath(path);
    CGContextAddPath(ctx, path);
    CGContextSetFillColorWithColor(ctx, yellow.CGColor);
    CGContextFillPath(ctx);
    CGContextAddPath(ctx, path);
    CGContextSetStrokeColorWithColor(ctx, dark.CGColor);
    CGContextSetLineWidth(ctx, 1.5);
    CGContextStrokePath(ctx);
    CGPathRelease(path);
    if (glossy) {
        CGContextSetFillColorWithColor(ctx, [UIColor colorWithWhite:1 alpha:0.30].CGColor);
        CGContextFillEllipseInRect(ctx, CGRectMake(-7, -10, 10, 5));
    }
}

static void PSDrawBox(CGContextRef ctx, BOOL glossy)
{
    UIColor *blue = [UIColor colorWithRed:0.29 green:0.64 blue:0.88 alpha:1.0];
    UIColor *dark = [UIColor colorWithRed:0.13 green:0.40 blue:0.62 alpha:1.0];
    UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(-19, -15, 38, 30) cornerRadius:5];
    [blue setFill];
    [path fill];
    [dark setStroke];
    path.lineWidth = 1.5;
    [path stroke];
    CGContextSetFillColorWithColor(ctx, [UIColor colorWithWhite:1 alpha:0.24].CGColor);
    CGContextFillRect(ctx, CGRectMake(-17, -13, 34, 8));
    if (glossy) {
        CGContextSetFillColorWithColor(ctx, [UIColor colorWithWhite:1 alpha:0.30].CGColor);
        CGContextFillRect(ctx, CGRectMake(-14, -11, 15, 4));
    }
}

void PSDrawShape(CGContextRef ctx, NSString *shape, CGRect rect, CGFloat angle, BOOL glossy)
{
    CGContextSaveGState(ctx);
    CGContextTranslateCTM(ctx, CGRectGetMidX(rect), CGRectGetMidY(rect));
    CGContextRotateCTM(ctx, angle);

    CGFloat scale = rect.size.width / 60.0;
    if (rect.size.height / 60.0 < scale) { scale = rect.size.height / 60.0; }
    CGContextScaleCTM(ctx, scale, scale);

    if ([shape isEqualToString:@"ball"]) {
        PSDrawBall(ctx, glossy);
    } else if ([shape isEqualToString:@"star"]) {
        PSDrawStar(ctx, glossy);
    } else if ([shape isEqualToString:@"box"]) {
        PSDrawBox(ctx, glossy);
    } else {
        PSDrawCat(ctx, glossy);
    }
    CGContextRestoreGState(ctx);
}

UIImage *PSImageForShape(NSString *shape, CGSize size, BOOL glossy)
{
    UIGraphicsBeginImageContextWithOptions(size, NO, 0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    PSDrawShape(ctx, shape, CGRectMake(2, 2, size.width - 4, size.height - 4), 0, glossy);
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}

UIImage *PSTabIcon(NSString *kind, UIColor *color)
{
    CGSize size = CGSizeMake(26, 26);
    UIGraphicsBeginImageContextWithOptions(size, NO, 0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGContextSetStrokeColorWithColor(ctx, color.CGColor);
    CGContextSetFillColorWithColor(ctx, color.CGColor);
    CGContextSetLineWidth(ctx, 2);
    CGContextSetLineCap(ctx, kCGLineCapRound);

    if ([kind isEqualToString:@"stage"]) {
        CGContextMoveToPoint(ctx, 6, 4);
        CGContextAddLineToPoint(ctx, 6, 22);
        CGContextStrokePath(ctx);
        CGContextMoveToPoint(ctx, 8, 5);
        CGContextAddLineToPoint(ctx, 21, 9);
        CGContextAddLineToPoint(ctx, 8, 14);
        CGContextClosePath(ctx);
        CGContextFillPath(ctx);
    } else {
        NSInteger i;
        for (i = 0; i < 3; i++) {
            UIBezierPath *p = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(4, 3 + i * 7, 18, 5) cornerRadius:2];
            [color setFill];
            [p fill];
        }
    }
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}
