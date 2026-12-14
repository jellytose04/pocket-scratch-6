#import <UIKit/UIKit.h>

@class PSBlock;
@class PSStudio;

typedef void (^PSBlockEditHandler)(void);

@interface PSBlockEditorViewController : UITableViewController <UIAlertViewDelegate, UIActionSheetDelegate>

@property (nonatomic, copy) PSBlockEditHandler onDelete;

- (instancetype)initWithBlock:(PSBlock *)block studio:(PSStudio *)studio;

@end
