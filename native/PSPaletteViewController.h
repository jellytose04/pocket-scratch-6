#import <UIKit/UIKit.h>

@class PSStudio;

typedef void (^PSBlockTypeHandler)(NSString *type);

@interface PSPaletteViewController : UITableViewController <UIAlertViewDelegate>

@property (nonatomic, copy) PSBlockTypeHandler onPick;

- (instancetype)initWithStudio:(PSStudio *)studio;

@end
