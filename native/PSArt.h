#import <UIKit/UIKit.h>

void PSDrawShape(CGContextRef context, NSString *shape, CGRect rect, CGFloat angle, BOOL glossy);
UIImage *PSImageForShape(NSString *shape, CGSize size, BOOL glossy);
UIImage *PSTabIcon(NSString *kind, UIColor *color);
