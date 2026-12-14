#import <UIKit/UIKit.h>

@class PSProject;
@class PSSprite;
@class PSStageView;

@protocol PSStageViewDelegate <NSObject>
- (void)stageView:(PSStageView *)view didTapSprite:(PSSprite *)sprite;
@optional
- (void)stageViewDidTapEmpty:(PSStageView *)view;
@end

@interface PSStageView : UIView

@property (nonatomic, strong) PSProject *project;
@property (nonatomic, weak) id<PSStageViewDelegate> delegate;

- (void)reload;

@end
