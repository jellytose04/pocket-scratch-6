#import "PSStageViewController.h"
#import "PSStudio.h"
#import "PSModel.h"
#import "PSStageView.h"
#import "PSTheme.h"
#import "PSArt.h"
#import "PSRuntime.h"

@interface PSSpriteChipButton : UIButton
@property (nonatomic, strong) PSSprite *sprite;
@property (nonatomic, strong) UIImage *thumbnail;
- (void)refresh;
@end

@implementation PSSpriteChipButton

- (id)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.opaque = NO;
        self.showsTouchWhenHighlighted = NO;
    }
    return self;
}

- (void)setSelected:(BOOL)selected
{
    [super setSelected:selected];
    [self setNeedsDisplay];
}

- (void)refresh
{
    if (self.sprite) {
        self.thumbnail = PSImageForShape(self.sprite.shape, CGSizeMake(42, 42), [PSTheme isIOS6]);
    }
    [self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect
{
    CGRect bg = CGRectInset(self.bounds, 2, 2);
    UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:bg cornerRadius:7];
    if (self.selected) {
        [[PSTheme accentColor] setFill];
        [path fill];
        [[UIColor colorWithWhite:1 alpha:0.30] setStroke];
    } else {
        [[PSTheme panelColor] setFill];
        [path fill];
        [[UIColor colorWithWhite:0 alpha:0.14] setStroke];
    }
    path.lineWidth = 1;
    [path stroke];

    CGFloat imageX = (self.bounds.size.width - 42) / 2.0;
    [self.thumbnail drawInRect:CGRectMake(imageX, 4, 42, 42)];
    UIColor *nameColor = self.selected ? [UIColor whiteColor] : [PSTheme textColor];
    [nameColor setFill];
    NSString *name = self.sprite.name ? self.sprite.name : @"Sprite";
    [name drawInRect:CGRectMake(3, 49, self.bounds.size.width - 6, 14)
           withFont:[UIFont boldSystemFontOfSize:10]
      lineBreakMode:NSLineBreakByTruncatingTail
          alignment:NSTextAlignmentCenter];
}

@end

@interface PSStageViewController () <PSStageViewDelegate>
@property (nonatomic, strong) PSStudio *studio;
@property (nonatomic, strong) UIView *headerView;
@property (nonatomic, strong) UIButton *nameButton;
@property (nonatomic, strong) PSStageView *stageView;
@property (nonatomic, strong) UIScrollView *spriteScroll;
@property (nonatomic, strong) NSMutableArray *chips;
@property (nonatomic, strong) UIView *headerLine;
- (void)reloadAll;
- (void)applyTheme;
- (void)reloadSprites;
- (void)reloadStage;
- (void)chipTapped:(PSSpriteChipButton *)chip;
- (void)renameTapped;
- (void)addSpriteTapped;
@end

@implementation PSStageViewController

- (instancetype)initWithStudio:(PSStudio *)studio
{
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _studio = studio;
        _chips = [NSMutableArray array];
        self.title = @"Stage";
    }
    return self;
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    self.view.backgroundColor = [PSTheme pageColor];

    CGFloat width = self.view.bounds.size.width;
    self.headerView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 34)];
    self.headerView.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.view addSubview:self.headerView];

    self.nameButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.nameButton.frame = CGRectMake(10, 0, width - 52, 34);
    self.nameButton.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    self.nameButton.titleLabel.font = [UIFont boldSystemFontOfSize:14];
    [self.nameButton addTarget:self action:@selector(renameTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.headerView addSubview:self.nameButton];

    UIButton *addButton = [UIButton buttonWithType:UIButtonTypeRoundedRect];
    addButton.frame = CGRectMake(width - 40, 4, 30, 26);
    [addButton setTitle:@"+" forState:UIControlStateNormal];
    addButton.titleLabel.font = [UIFont boldSystemFontOfSize:20];
    [addButton addTarget:self action:@selector(addSpriteTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.headerView addSubview:addButton];

    self.headerLine = [[UIView alloc] initWithFrame:CGRectMake(0, 33, width, 1)];
    self.headerLine.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.headerView addSubview:self.headerLine];

    self.stageView = [[PSStageView alloc] initWithFrame:CGRectMake(0, 34, width, 240)];
    self.stageView.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.stageView.project = self.studio.project;
    self.stageView.delegate = self;
    [self.view addSubview:self.stageView];

    self.spriteScroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 282, width, 76)];
    self.spriteScroll.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.spriteScroll.showsHorizontalScrollIndicator = NO;
    self.spriteScroll.showsVerticalScrollIndicator = NO;
    self.spriteScroll.alwaysBounceHorizontal = YES;
    self.spriteScroll.scrollsToTop = NO;
    [self.view addSubview:self.spriteScroll];

    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self selector:@selector(reloadAll) name:PSProjectChangedNotification object:nil];
    [center addObserver:self selector:@selector(applyTheme) name:PSThemeChangedNotification object:nil];
    [center addObserver:self selector:@selector(reloadStage) name:PSRuntimeTickNotification object:nil];
    [center addObserver:self selector:@selector(reloadStage) name:PSRuntimeStateChangedNotification object:nil];

    [self applyTheme];
    [self reloadAll];
}

- (void)dealloc
{
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)reloadStage
{
    [self.stageView reload];
}

- (void)reloadAll
{
    self.stageView.project = self.studio.project;
    [self.nameButton setTitle:self.studio.project.name forState:UIControlStateNormal];
    [self reloadSprites];
    [self.stageView reload];
}

- (void)reloadSprites
{
    CGFloat offset = self.spriteScroll.contentOffset.x;
    for (UIView *view in [self.spriteScroll subviews]) {
        [view removeFromSuperview];
    }
    [self.chips removeAllObjects];

    NSArray *sprites = self.studio.project.sprites;
    for (NSUInteger i = 0; i < sprites.count; i++) {
        PSSprite *sprite = [sprites objectAtIndex:i];
        if (![sprite isKindOfClass:[PSSprite class]]) { continue; }
        PSSpriteChipButton *chip = [[PSSpriteChipButton alloc] initWithFrame:CGRectMake(8 + (CGFloat)i * 66, 3, 62, 68)];
        chip.sprite = sprite;
        chip.tag = (NSInteger)i;
        chip.selected = ((NSInteger)i == self.studio.project.currentSpriteIndex);
        [chip refresh];
        [chip addTarget:self action:@selector(chipTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.spriteScroll addSubview:chip];
        [self.chips addObject:chip];
    }
    self.spriteScroll.contentSize = CGSizeMake(8 + (CGFloat)sprites.count * 66 + 8, 74);
    self.spriteScroll.contentOffset = CGPointMake(offset, 0);

    if (self.studio.project.currentSpriteIndex >= 0 && self.studio.project.currentSpriteIndex < (NSInteger)self.chips.count) {
        PSSpriteChipButton *selected = [self.chips objectAtIndex:(NSUInteger)self.studio.project.currentSpriteIndex];
        [self.spriteScroll scrollRectToVisible:CGRectInset(selected.frame, -6, 0) animated:NO];
    }
}

- (void)chipTapped:(PSSpriteChipButton *)chip
{
    [self.studio selectSpriteAtIndex:chip.tag];
}

- (void)applyTheme
{
    self.view.backgroundColor = [PSTheme pageColor];
    self.headerView.backgroundColor = [PSTheme panelColor];
    self.headerLine.backgroundColor = [UIColor colorWithWhite:0 alpha:0.16];
    self.spriteScroll.backgroundColor = [PSTheme panelColor];
    [self.nameButton setTitleColor:[PSTheme textColor] forState:UIControlStateNormal];
    self.stageView.backgroundColor = [PSTheme stageColor];
    [self.stageView reload];
    for (PSSpriteChipButton *chip in self.chips) {
        [chip refresh];
    }
    self.nameButton.titleLabel.font = [UIFont boldSystemFontOfSize:14];
}

- (void)renameTapped
{
    [[NSNotificationCenter defaultCenter] postNotificationName:PSRequestRenameNotification object:self];
}

- (void)addSpriteTapped
{
    [[NSNotificationCenter defaultCenter] postNotificationName:PSRequestAddSpriteNotification object:self];
}

- (void)stageView:(PSStageView *)view didTapSprite:(PSSprite *)sprite
{
    NSUInteger index = [self.studio.project.sprites indexOfObjectIdenticalTo:sprite];
    if (index != NSNotFound) {
        [self.studio selectSpriteAtIndex:(NSInteger)index];
    }
    [self.studio.runtime clickSprite:sprite];
}

@end
