#import "PSStageView.h"
#import "PSModel.h"
#import "PSTheme.h"
#import "PSArt.h"
#import <math.h>

@interface PSStageView ()
- (void)drawBubbleForSprite:(PSSprite *)sprite context:(CGContextRef)context px:(CGFloat)px py:(CGFloat)py radius:(CGFloat)radius;
@end

@implementation PSStageView

- (id)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [PSTheme stageColor];
        self.opaque = YES;
        self.userInteractionEnabled = YES;
        self.multipleTouchEnabled = NO;
    }
    return self;
}

- (void)reload
{
    [self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect
{
    CGContextRef context = UIGraphicsGetCurrentContext();
    CGContextSetFillColorWithColor(context, [PSTheme stageColor].CGColor);
    CGContextFillRect(context, self.bounds);

    CGFloat width = self.bounds.size.width;
    CGFloat height = self.bounds.size.height;
    CGFloat scaleX = width / 480.0;
    CGFloat scaleY = height / 360.0;

    if (!self.project) {
        return;
    }

    PSSprite *selected = [self.project currentSprite];

    for (PSSprite *sprite in self.project.sprites) {
        if (![sprite isKindOfClass:[PSSprite class]] || !sprite.visible) { continue; }
        CGFloat px = width / 2.0 + sprite.x * scaleX;
        CGFloat py = height / 2.0 - sprite.y * scaleY;
        CGFloat radius = sprite.radius * scaleX;
        CGFloat angle = (sprite.direction - 90.0) * M_PI / 180.0;
        CGRect shapeRect = CGRectMake(px - radius, py - radius, radius * 2.0, radius * 2.0);

        /* A soft shadow gives the stage some depth on both skins. */
        CGContextSaveGState(context);
        CGContextSetFillColorWithColor(context, [UIColor colorWithWhite:0 alpha:0.10].CGColor);
        CGContextFillEllipseInRect(context, CGRectMake(px - radius * 0.65, py + radius * 0.72, radius * 1.3, radius * 0.35));
        CGContextRestoreGState(context);

        PSDrawShape(context, sprite.shape, shapeRect, angle, [PSTheme isIOS6]);

        if (sprite == selected) {
            CGContextSaveGState(context);
            CGContextSetStrokeColorWithColor(context, [PSTheme accentColor].CGColor);
            CGContextSetLineWidth(context, 1.5);
            CGContextSetLineDash(context, NULL, (CGFloat[]){3.0, 3.0}, 2);
            CGContextStrokeEllipseInRect(context, CGRectInset(shapeRect, -1, -1));
            CGContextRestoreGState(context);
        }
    }

    for (PSSprite *sprite in self.project.sprites) {
        if (![sprite isKindOfClass:[PSSprite class]] || !sprite.visible) { continue; }
        if (!sprite.sayText || sprite.sayText.length == 0) { continue; }
        CGFloat px = width / 2.0 + sprite.x * scaleX;
        CGFloat py = height / 2.0 - sprite.y * scaleY;
        [self drawBubbleForSprite:sprite context:context px:px py:py radius:sprite.radius * scaleX];
    }

    /* A subtle frame keeps the stage separate from the page. */
    CGContextSetStrokeColorWithColor(context, [UIColor colorWithWhite:0 alpha:0.18].CGColor);
    CGContextSetLineWidth(context, 1);
    CGContextStrokeRect(context, CGRectMake(0.5, 0.5, width - 1, height - 1));
}

- (void)drawBubbleForSprite:(PSSprite *)sprite context:(CGContextRef)context px:(CGFloat)px py:(CGFloat)py radius:(CGFloat)radius
{
    UIFont *font = [UIFont systemFontOfSize:11];
    NSString *text = sprite.sayText;
    CGSize maxSize = CGSizeMake(190, 58);
    CGSize textSize = [text sizeWithFont:font constrainedToSize:maxSize lineBreakMode:NSLineBreakByWordWrapping];
    CGFloat bubbleW = ceil(textSize.width) + 14.0;
    if (bubbleW < 34) { bubbleW = 34; }
    CGFloat bubbleH = ceil(textSize.height) + 10.0;
    CGFloat bubbleX = px - bubbleW / 2.0;
    CGFloat bubbleY = py - radius - bubbleH - 12.0;
    BOOL below = NO;
    if (bubbleY < 4) {
        bubbleY = py + radius + 12.0;
        below = YES;
    }
    if (bubbleX < 4) { bubbleX = 4; }
    if (bubbleX + bubbleW > self.bounds.size.width - 4) {
        bubbleX = self.bounds.size.width - bubbleW - 4;
    }
    if (bubbleY + bubbleH > self.bounds.size.height - 4) {
        bubbleY = self.bounds.size.height - bubbleH - 4;
    }

    CGRect bubble = CGRectMake(bubbleX, bubbleY, bubbleW, bubbleH);
    UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:bubble cornerRadius:8];
    CGContextSaveGState(context);
    CGContextSetShadowWithColor(context, CGSizeMake(0, 1), 2.0, [UIColor colorWithWhite:0 alpha:0.18].CGColor);
    [[UIColor whiteColor] setFill];
    [path fill];
    CGContextRestoreGState(context);
    [[UIColor colorWithWhite:0 alpha:0.28] setStroke];
    path.lineWidth = 1;
    [path stroke];

    if (sprite.sayIsThink) {
        CGContextSetFillColorWithColor(context, [UIColor colorWithWhite:0.75 alpha:0.9].CGColor);
        CGFloat dotY = below ? bubbleY - 8 : bubbleY + bubbleH + 6;
        CGContextFillEllipseInRect(context, CGRectMake(px - 6, dotY, 4, 4));
        CGContextFillEllipseInRect(context, CGRectMake(px + 1, dotY + 6, 3, 3));
    } else {
        CGContextSetFillColorWithColor(context, [UIColor whiteColor].CGColor);
        CGContextSetStrokeColorWithColor(context, [UIColor colorWithWhite:0 alpha:0.28].CGColor);
        CGContextSetLineWidth(context, 1);
        CGFloat tipY = below ? bubbleY : bubbleY + bubbleH;
        CGFloat baseY = below ? bubbleY + 1 : bubbleY + bubbleH - 1;
        CGContextMoveToPoint(context, px - 5, baseY);
        CGContextAddLineToPoint(context, px + 5, baseY);
        CGContextAddLineToPoint(context, px, tipY + (below ? -7 : 7));
        CGContextClosePath(context);
        CGContextDrawPath(context, kCGPathFillStroke);
    }

    [[UIColor colorWithWhite:0.12 alpha:1.0] setFill];
    [text drawInRect:CGRectMake(bubble.origin.x + 7, bubble.origin.y + 5, bubble.size.width - 14, bubble.size.height - 10)
            withFont:font
       lineBreakMode:NSLineBreakByWordWrapping
           alignment:NSTextAlignmentCenter];
}

- (void)touchesEnded:(NSSet *)touches withEvent:(UIEvent *)event
{
    UITouch *touch = [touches anyObject];
    CGPoint point = [touch locationInView:self];
    CGFloat width = self.bounds.size.width;
    CGFloat height = self.bounds.size.height;
    CGFloat scaleX = width / 480.0;
    CGFloat scaleY = height / 360.0;
    double stageX = (point.x - width / 2.0) / scaleX;
    double stageY = (height / 2.0 - point.y) / scaleY;
    NSArray *sprites = self.project.sprites;
    for (NSInteger i = (NSInteger)sprites.count - 1; i >= 0; i--) {
        PSSprite *sprite = [sprites objectAtIndex:(NSUInteger)i];
        if (![sprite isKindOfClass:[PSSprite class]] || !sprite.visible) { continue; }
        double radius = sprite.radius;
        if (radius < 20) { radius = 20; }
        double dx = stageX - sprite.x;
        double dy = stageY - sprite.y;
        if (dx * dx + dy * dy <= radius * radius) {
            if ([self.delegate respondsToSelector:@selector(stageView:didTapSprite:)]) {
                [self.delegate stageView:self didTapSprite:sprite];
            }
            return;
        }
    }
    if ([self.delegate respondsToSelector:@selector(stageViewDidTapEmpty:)]) {
        [self.delegate stageViewDidTapEmpty:self];
    }
}

@end
