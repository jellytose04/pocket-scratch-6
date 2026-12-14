#import "PSScriptsViewController.h"
#import "PSStudio.h"
#import "PSModel.h"
#import "PSBlockDefs.h"
#import "PSTheme.h"
#import "PSPaletteViewController.h"
#import "PSBlockEditorViewController.h"
#import <QuartzCore/QuartzCore.h>

typedef NS_ENUM(NSInteger, PSRowKind) {
    PSRowKindBlock = 0,
    PSRowKindPlaceholder,
    PSRowKindElse
};

@interface PSRow : NSObject
@property (nonatomic, assign) PSRowKind kind;
@property (nonatomic, strong) PSBlock *block;
@property (nonatomic, strong) NSMutableArray *parent;
@property (nonatomic, assign) NSUInteger index;
@property (nonatomic, assign) NSInteger depth;
@property (nonatomic, strong) NSMutableArray *branchTarget;
@property (nonatomic, strong) UIColor *spineColor;
- (CGFloat)rowHeight;
@end

@implementation PSRow
- (CGFloat)rowHeight
{
    if (self.kind == PSRowKindPlaceholder) { return 36; }
    if (self.kind == PSRowKindElse) { return 27; }
    PSBlockDef *def = [PSBlockDef defForType:self.block.type];
    if (def && def.shape == PSBlockShapeHat) { return 48; }
    return 40;
}
@end

@interface PSBlockCell : UITableViewCell
@property (nonatomic, strong) PSRow *row;
@property (nonatomic, assign) BOOL blockSelected;
- (void)configureWithRow:(PSRow *)row selected:(BOOL)selected;
@end

@implementation PSBlockCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier
{
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.contentView.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        self.opaque = NO;
    }
    return self;
}

- (void)prepareForReuse
{
    [super prepareForReuse];
    self.row = nil;
    self.blockSelected = NO;
}

- (void)configureWithRow:(PSRow *)row selected:(BOOL)selected
{
    self.row = row;
    self.blockSelected = selected;
    if (row.kind == PSRowKindBlock) {
        self.accessoryType = UITableViewCellAccessoryDetailDisclosureButton;
        self.accessibilityLabel = [row.block displayTitle];
    } else {
        self.accessoryType = UITableViewCellAccessoryNone;
        self.accessibilityLabel = (row.kind == PSRowKindElse) ? @"Else branch" : @"Add block here";
    }
    [self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect
{
    [super drawRect:rect];
    PSRow *row = self.row;
    if (!row) { return; }

    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGFloat inset = 8.0 + (CGFloat)row.depth * 14.0;
    CGFloat right = self.bounds.size.width - 34.0;

    if (row.spineColor && row.depth > 0) {
        CGContextSetStrokeColorWithColor(ctx, [row.spineColor colorWithAlphaComponent:0.68].CGColor);
        CGContextSetLineWidth(ctx, 2);
        CGContextMoveToPoint(ctx, inset - 6, 0);
        CGContextAddLineToPoint(ctx, inset - 6, self.bounds.size.height);
        CGContextStrokePath(ctx);
    }

    if (row.kind == PSRowKindElse) {
        BOOL empty = row.branchTarget.count == 0;
        CGFloat width = empty ? 102 : 46;
        CGRect tab = CGRectMake(inset + 2, 3, width, 20);
        UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:tab cornerRadius:5];
        [[UIColor colorWithWhite:0.48 alpha:1.0] setFill];
        [path fill];
        if (self.blockSelected) {
            [[PSTheme accentColor] setStroke];
            path.lineWidth = 2;
            [path stroke];
        }
        [[UIColor whiteColor] setFill];
        NSString *label = empty ? @"else + add" : @"else";
        [label drawInRect:CGRectMake(tab.origin.x + 5, tab.origin.y + 4, tab.size.width - 10, 13)
                 withFont:[UIFont boldSystemFontOfSize:10]
            lineBreakMode:NSLineBreakByTruncatingTail
                alignment:NSLeftTextAlignment];
        return;
    }

    CGRect blockRect;
    if (row.kind == PSRowKindPlaceholder) {
        blockRect = CGRectMake(inset, 2, right - inset, 31);
    } else {
        PSBlockDef *def = [PSBlockDef defForType:row.block.type];
        if (def && def.shape == PSBlockShapeHat) {
            blockRect = CGRectMake(inset, 10, right - inset, 34);
        } else {
            blockRect = CGRectMake(inset, 1, right - inset, 37);
        }
    }

    UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:blockRect cornerRadius:6];

    if (row.kind == PSRowKindPlaceholder) {
        [[PSTheme panelColor] setFill];
        [path fill];
        [[PSTheme accentColor] setStroke];
        path.lineWidth = 1;
        CGFloat dashes[] = {4, 3};
        [path setLineDash:dashes count:2 phase:0];
        [path stroke];
        [[PSTheme mutedTextColor] setFill];
        NSString *label = @"+ add blocks here";
        [label drawInRect:CGRectMake(blockRect.origin.x + 10, blockRect.origin.y + 8, blockRect.size.width - 16, 16)
                 withFont:[UIFont systemFontOfSize:11]
            lineBreakMode:NSLineBreakByTruncatingTail
                alignment:NSLeftTextAlignment];
        if (self.blockSelected) {
            [[PSTheme accentColor] setStroke];
            path.lineWidth = 2;
            [path setLineDash:NULL count:0 phase:0];
            [path stroke];
        }
        return;
    }

    PSBlockDef *def = [PSBlockDef defForType:row.block.type];
    if (!def) { return; }
    UIColor *fill = [PSTheme categoryColor:def.category];
    UIColor *border = [PSTheme categoryBorderColor:def.category];

    [fill setFill];
    [path fill];

    if ([PSTheme isIOS6]) {
        CGContextSaveGState(ctx);
        [path addClip];
        CGContextSetFillColorWithColor(ctx, [UIColor colorWithWhite:1 alpha:0.16].CGColor);
        CGContextFillRect(ctx, CGRectMake(blockRect.origin.x, blockRect.origin.y, blockRect.size.width, blockRect.size.height * 0.45));
        CGContextSetFillColorWithColor(ctx, [UIColor colorWithWhite:0 alpha:0.12].CGColor);
        CGContextFillRect(ctx, CGRectMake(blockRect.origin.x, blockRect.origin.y + blockRect.size.height - 3, blockRect.size.width, 3));
        CGContextRestoreGState(ctx);
    }

    [border setStroke];
    path.lineWidth = 1;
    [path stroke];

    CGFloat textX = blockRect.origin.x + 10;
    if (def.shape == PSBlockShapeHat) {
        CGContextSetFillColorWithColor(ctx, [UIColor whiteColor].CGColor);
        CGContextSetStrokeColorWithColor(ctx, [UIColor whiteColor].CGColor);
        CGContextMoveToPoint(ctx, blockRect.origin.x + 9, blockRect.origin.y + 7);
        CGContextAddLineToPoint(ctx, blockRect.origin.x + 9, blockRect.origin.y + 27);
        CGContextSetLineWidth(ctx, 2);
        CGContextStrokePath(ctx);
        CGContextMoveToPoint(ctx, blockRect.origin.x + 11, blockRect.origin.y + 8);
        CGContextAddLineToPoint(ctx, blockRect.origin.x + 22, blockRect.origin.y + 12);
        CGContextAddLineToPoint(ctx, blockRect.origin.x + 11, blockRect.origin.y + 17);
        CGContextClosePath(ctx);
        CGContextFillPath(ctx);
        textX = blockRect.origin.x + 26;
    }

    if (def.shape == PSBlockShapeC) {
        CGFloat cx = blockRect.origin.x + blockRect.size.width - 13;
        CGFloat cy = blockRect.origin.y + blockRect.size.height / 2.0;
        CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithWhite:1 alpha:0.8].CGColor);
        CGContextSetLineWidth(ctx, 1.5);
        CGContextMoveToPoint(ctx, cx - 3, cy - 2);
        CGContextAddLineToPoint(ctx, cx, cy + 1);
        CGContextAddLineToPoint(ctx, cx + 3, cy - 2);
        CGContextStrokePath(ctx);
    }

    CGContextSaveGState(ctx);
    CGContextSetShadowWithColor(ctx, CGSizeMake(0, 1), 0, [UIColor colorWithWhite:0 alpha:0.22].CGColor);
    [[PSTheme blockTextColor] setFill];
    NSString *title = [row.block displayTitle];
    [title drawInRect:CGRectMake(textX, blockRect.origin.y + 10, blockRect.origin.x + blockRect.size.width - textX - 10, 18)
             withFont:[PSTheme blockFont]
        lineBreakMode:NSLineBreakByTruncatingTail
            alignment:NSLeftTextAlignment];
    CGContextRestoreGState(ctx);

    if (self.blockSelected) {
        UIBezierPath *outline = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(blockRect, -1, -1) cornerRadius:7];
        [[UIColor colorWithWhite:1 alpha:0.95] setStroke];
        outline.lineWidth = 2;
        [outline stroke];
    }
}

@end

@interface PSScriptsViewController () <UITableViewDataSource, UITableViewDelegate, UIAlertViewDelegate>
@property (nonatomic, strong) PSStudio *studio;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UIToolbar *toolbar;
@property (nonatomic, strong) UILabel *spriteLabel;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, strong) UILabel *hintLabel;
@property (nonatomic, strong) UIBarButtonItem *trashItem;
@property (nonatomic, strong) NSMutableArray *rows;
@property (nonatomic, strong) PSBlock *selectedBlock;
@property (nonatomic, strong) NSMutableArray *selectedBranch;
@property (nonatomic, strong) PSBlock *pendingDelete;
- (void)applyTheme;
- (void)reloadRowsPreservingScroll;
- (void)rebuildRows;
- (void)appendRowsForList:(NSMutableArray *)list depth:(NSInteger)depth spine:(UIColor *)spine;
- (NSMutableArray *)parentListForBlock:(PSBlock *)target inList:(NSMutableArray *)list;
- (void)insertBlockType:(NSString *)type;
- (void)addBlockTapped;
- (void)trashTapped;
- (void)deleteBlock:(PSBlock *)block;
- (void)openEditorForBlock:(PSBlock *)block;
- (void)scrollToBlock:(PSBlock *)block;
@end

@implementation PSScriptsViewController

- (instancetype)initWithStudio:(PSStudio *)studio
{
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _studio = studio;
        _rows = [NSMutableArray array];
        self.title = @"Code";
    }
    return self;
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    self.view.backgroundColor = [PSTheme pageColor];

    CGFloat width = self.view.bounds.size.width;
    self.toolbar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, width, 44)];
    self.toolbar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.view addSubview:self.toolbar];

    self.spriteLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 108, 24)];
    self.spriteLabel.backgroundColor = [UIColor clearColor];
    self.spriteLabel.font = [UIFont boldSystemFontOfSize:12];
    self.spriteLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    self.spriteLabel.text = @"Scripts";
    UIBarButtonItem *labelItem = [[UIBarButtonItem alloc] initWithCustomView:self.spriteLabel];
    UIBarButtonItem *flex = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil];
    UIBarButtonItem *add = [[UIBarButtonItem alloc] initWithTitle:@"+ Block" style:UIBarButtonItemStyleBordered target:self action:@selector(addBlockTapped)];
    self.trashItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemTrash target:self action:@selector(trashTapped)];
    self.trashItem.enabled = NO;
    [self.toolbar setItems:@[labelItem, flex, add, self.trashItem] animated:NO];

    self.table = [[UITableView alloc] initWithFrame:CGRectMake(0, 44, width, self.view.bounds.size.height - 44) style:UITableViewStylePlain];
    self.table.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.backgroundColor = [PSTheme pageColor];
    self.table.contentInset = UIEdgeInsetsMake(4, 0, 8, 0);
    [self.view addSubview:self.table];

    self.emptyLabel = [[UILabel alloc] initWithFrame:CGRectMake(24, 128, width - 48, 70)];
    self.emptyLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.emptyLabel.backgroundColor = [UIColor clearColor];
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    self.emptyLabel.numberOfLines = 2;
    self.emptyLabel.font = [UIFont systemFontOfSize:14];
    self.emptyLabel.text = @"No blocks yet.\nTap + Block to start.";
    self.emptyLabel.userInteractionEnabled = NO;
    [self.view addSubview:self.emptyLabel];

    self.hintLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, width, 28)];
    self.hintLabel.backgroundColor = [UIColor clearColor];
    self.hintLabel.textAlignment = NSTextAlignmentCenter;
    self.hintLabel.font = [UIFont systemFontOfSize:10];
    self.hintLabel.text = @"Tap a block to target it. Tap (i) to edit.";
    self.table.tableFooterView = self.hintLabel;

    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self selector:@selector(reloadRowsPreservingScroll) name:PSProjectChangedNotification object:nil];
    [center addObserver:self selector:@selector(applyTheme) name:PSThemeChangedNotification object:nil];

    [self applyTheme];
    [self reloadRowsPreservingScroll];
}

- (void)dealloc
{
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)applyTheme
{
    self.view.backgroundColor = [PSTheme pageColor];
    self.table.backgroundColor = [UIColor colorWithPatternImage:[PSTheme patternImage]];
    self.spriteLabel.textColor = [PSTheme textColor];
    self.emptyLabel.textColor = [PSTheme mutedTextColor];
    self.hintLabel.textColor = [PSTheme mutedTextColor];
    [PSTheme applyToolbar:self.toolbar];
    [self.table reloadData];
}

- (void)reloadRowsPreservingScroll
{
    CGPoint offset = self.table.contentOffset;
    [self rebuildRows];

    BOOL blockFound = NO;
    BOOL branchFound = NO;
    for (PSRow *row in self.rows) {
        if (row.block && row.block == self.selectedBlock) { blockFound = YES; }
        if (row.branchTarget && row.branchTarget == self.selectedBranch) { branchFound = YES; }
    }
    if (!blockFound) { self.selectedBlock = nil; }
    if (!branchFound) { self.selectedBranch = nil; }
    if (self.selectedBlock) { self.selectedBranch = nil; }

    PSSprite *sprite = [self.studio.project currentSprite];
    self.spriteLabel.text = sprite ? [NSString stringWithFormat:@"%@ scripts", sprite.name] : @"Scripts";
    self.trashItem.enabled = (self.selectedBlock != nil);
    self.emptyLabel.hidden = (self.rows.count > 0);

    [self.table reloadData];
    self.table.contentOffset = offset;
}

- (void)rebuildRows
{
    [self.rows removeAllObjects];
    PSSprite *sprite = [self.studio.project currentSprite];
    if (![sprite isKindOfClass:[PSSprite class]] || ![sprite.blocks isKindOfClass:[NSArray class]]) { return; }
    [self appendRowsForList:sprite.blocks depth:0 spine:nil];
}

- (void)appendRowsForList:(NSMutableArray *)list depth:(NSInteger)depth spine:(UIColor *)spine
{
    NSUInteger i;
    for (i = 0; i < list.count; i++) {
        PSBlock *block = [list objectAtIndex:i];
        if (![block isKindOfClass:[PSBlock class]]) { continue; }
        PSBlockDef *def = [PSBlockDef defForType:block.type];
        if (!def) { continue; }

        PSRow *row = [[PSRow alloc] init];
        row.kind = PSRowKindBlock;
        row.block = block;
        row.parent = list;
        row.index = i;
        row.depth = depth;
        row.spineColor = spine;
        [self.rows addObject:row];

        if (def.shape == PSBlockShapeC) {
            UIColor *childSpine = [PSTheme categoryColor:def.category];
            if (block.branch.count == 0) {
                PSRow *placeholder = [[PSRow alloc] init];
                placeholder.kind = PSRowKindPlaceholder;
                placeholder.depth = depth + 1;
                placeholder.branchTarget = block.branch;
                placeholder.spineColor = childSpine;
                [self.rows addObject:placeholder];
            } else {
                [self appendRowsForList:block.branch depth:depth + 1 spine:childSpine];
            }

            if (def.hasElse) {
                PSRow *elseRow = [[PSRow alloc] init];
                elseRow.kind = PSRowKindElse;
                elseRow.depth = depth + 1;
                elseRow.branchTarget = block.branch2;
                elseRow.spineColor = childSpine;
                [self.rows addObject:elseRow];
                if (block.branch2.count > 0) {
                    [self appendRowsForList:block.branch2 depth:depth + 1 spine:childSpine];
                }
            }
        }
    }
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section
{
    return (NSInteger)self.rows.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath
{
    PSRow *row = [self.rows objectAtIndex:(NSUInteger)indexPath.row];
    return [row rowHeight];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath
{
    PSBlockCell *cell = [tableView dequeueReusableCellWithIdentifier:@"PSBlockCell"];
    if (!cell) {
        cell = [[PSBlockCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"PSBlockCell"];
    }
    PSRow *row = [self.rows objectAtIndex:(NSUInteger)indexPath.row];
    BOOL selected = NO;
    if (row.kind == PSRowKindBlock) {
        selected = (row.block == self.selectedBlock);
    } else {
        selected = (row.branchTarget == self.selectedBranch);
    }
    [cell configureWithRow:row selected:selected];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath
{
    [tableView deselectRowAtIndexPath:indexPath animated:NO];
    if (indexPath.row < 0 || indexPath.row >= (NSInteger)self.rows.count) { return; }
    PSRow *row = [self.rows objectAtIndex:(NSUInteger)indexPath.row];

    if (row.kind == PSRowKindPlaceholder || row.kind == PSRowKindElse) {
        if (self.selectedBranch == row.branchTarget) {
            self.selectedBranch = nil;
        } else {
            self.selectedBranch = row.branchTarget;
            self.selectedBlock = nil;
        }
        [self reloadRowsPreservingScroll];
        return;
    }

    if (self.selectedBlock == row.block) {
        self.selectedBlock = nil;
        self.selectedBranch = nil;
    } else {
        self.selectedBlock = row.block;
        self.selectedBranch = nil;
    }
    [self reloadRowsPreservingScroll];
}

- (void)tableView:(UITableView *)tableView accessoryButtonTappedForRowWithIndexPath:(NSIndexPath *)indexPath
{
    PSRow *row = [self.rows objectAtIndex:(NSUInteger)indexPath.row];
    if (row.kind != PSRowKindBlock || !row.block) { return; }
    self.selectedBlock = row.block;
    self.selectedBranch = nil;
    [self reloadRowsPreservingScroll];
    [self openEditorForBlock:row.block];
}

- (void)addBlockTapped
{
    PSPaletteViewController *palette = [[PSPaletteViewController alloc] initWithStudio:self.studio];
    __weak PSScriptsViewController *weakSelf = self;
    palette.onPick = ^(NSString *type) {
        [weakSelf insertBlockType:type];
    };
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:palette];
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)insertBlockType:(NSString *)type
{
    PSBlockDef *def = [PSBlockDef defForType:type];
    PSSprite *sprite = [self.studio.project currentSprite];
    if (!def || !sprite) { return; }

    BOOL needsVariable = NO;
    NSInteger inputIndex;
    for (inputIndex = 0; inputIndex < (NSInteger)def.inputs.count; inputIndex++) {
        PSInputDef *input = [def.inputs objectAtIndex:(NSUInteger)inputIndex];
        if (input.kind == PSInputKindVariable) { needsVariable = YES; break; }
    }
    NSArray *variableNames = [[self.studio.project.vars allKeys] sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
    if (needsVariable && variableNames.count == 0) {
        UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Variable needed"
                                                        message:@"Create a variable from the Menu, then add this block."
                                                       delegate:nil
                                              cancelButtonTitle:@"OK"
                                              otherButtonTitles:nil];
        [alert show];
        return;
    }

    PSBlock *block = [PSBlock blockWithType:type];
    for (PSInputDef *input in def.inputs) {
        if (input.kind == PSInputKindVariable) {
            [block.inputs setObject:[variableNames objectAtIndex:0] forKey:input.key];
        }
    }

    if (def.shape == PSBlockShapeHat) {
        [sprite.blocks addObject:block];
    } else if (self.selectedBranch) {
        [self.selectedBranch addObject:block];
    } else if (self.selectedBlock) {
        NSMutableArray *parent = [self parentListForBlock:self.selectedBlock inList:sprite.blocks];
        if (parent) {
            NSUInteger index = [parent indexOfObjectIdenticalTo:self.selectedBlock];
            if (index != NSNotFound) {
                [parent insertObject:block atIndex:index + 1];
            } else {
                [sprite.blocks addObject:block];
            }
        } else {
            [sprite.blocks addObject:block];
        }
    } else {
        [sprite.blocks addObject:block];
    }

    self.selectedBlock = block;
    self.selectedBranch = nil;
    [self.studio markChanged];
    [self scrollToBlock:block];
}

- (NSMutableArray *)parentListForBlock:(PSBlock *)target inList:(NSMutableArray *)list
{
    for (PSBlock *block in list) {
        if (![block isKindOfClass:[PSBlock class]]) { continue; }
        if (block == target) { return list; }
        NSMutableArray *found = [self parentListForBlock:target inList:block.branch];
        if (found) { return found; }
        found = [self parentListForBlock:target inList:block.branch2];
        if (found) { return found; }
    }
    return nil;
}

- (void)scrollToBlock:(PSBlock *)block
{
    for (NSUInteger i = 0; i < self.rows.count; i++) {
        PSRow *row = [self.rows objectAtIndex:i];
        if (row.block == block) {
            NSIndexPath *path = [NSIndexPath indexPathForRow:(NSInteger)i inSection:0];
            [self.table scrollToRowAtIndexPath:path atScrollPosition:UITableViewScrollPositionMiddle animated:YES];
            return;
        }
    }
}

- (void)trashTapped
{
    if (!self.selectedBlock) {
        UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Select a block"
                                                        message:@"Tap the block you want to delete first."
                                                       delegate:nil
                                              cancelButtonTitle:@"OK"
                                              otherButtonTitles:nil];
        [alert show];
        return;
    }
    self.pendingDelete = self.selectedBlock;
    PSBlockDef *def = [PSBlockDef defForType:self.pendingDelete.type];
    NSString *message = (def && def.shape == PSBlockShapeHat)
        ? @"This removes the event and every block below it in the same script."
        : @"This also removes any blocks inside it.";
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Delete block?"
                                                    message:message
                                                   delegate:self
                                          cancelButtonTitle:@"Cancel"
                                          otherButtonTitles:@"Delete", nil];
    [alert show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex
{
    if (buttonIndex == 1 && self.pendingDelete) {
        PSBlock *block = self.pendingDelete;
        self.pendingDelete = nil;
        [self deleteBlock:block];
    } else {
        self.pendingDelete = nil;
    }
}

- (void)deleteBlock:(PSBlock *)block
{
    PSSprite *sprite = [self.studio.project currentSprite];
    if (!block || !sprite) { return; }
    NSMutableArray *parent = [self parentListForBlock:block inList:sprite.blocks];
    if (!parent) { return; }
    PSBlockDef *def = [PSBlockDef defForType:block.type];

    if (parent == sprite.blocks && def && def.shape == PSBlockShapeHat) {
        NSUInteger start = [parent indexOfObjectIdenticalTo:block];
        if (start == NSNotFound) { return; }
        NSUInteger end = start + 1;
        while (end < parent.count) {
            PSBlock *next = [parent objectAtIndex:end];
            PSBlockDef *nextDef = [PSBlockDef defForType:next.type];
            if (nextDef && nextDef.shape == PSBlockShapeHat) { break; }
            end += 1;
        }
        [parent removeObjectsInRange:NSMakeRange(start, end - start)];
    } else {
        [parent removeObjectIdenticalTo:block];
    }

    if (self.selectedBlock == block) { self.selectedBlock = nil; }
    [self.studio markChanged];
}

- (void)openEditorForBlock:(PSBlock *)block
{
    PSBlockEditorViewController *editor = [[PSBlockEditorViewController alloc] initWithBlock:block studio:self.studio];
    __weak PSScriptsViewController *weakSelf = self;
    editor.onDelete = ^{
        [weakSelf deleteBlock:block];
    };
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:editor];
    [self presentViewController:nav animated:YES completion:nil];
}

@end
