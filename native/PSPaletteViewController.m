#import "PSPaletteViewController.h"
#import "PSStudio.h"
#import "PSModel.h"
#import "PSBlockDefs.h"
#import "PSTheme.h"

@interface PSPaletteViewController ()
@property (nonatomic, strong) PSStudio *studio;
@property (nonatomic, strong) NSArray *categoryOrder;
@property (nonatomic, copy) NSString *pendingType;
@property (nonatomic, assign) BOOL pendingForBlock;
@property (nonatomic, strong) NSMutableDictionary *swatches;
- (NSArray *)defsForSection:(NSInteger)section;
- (BOOL)isNewVariableRow:(NSIndexPath *)indexPath;
- (void)showNewVariableAlertForBlock:(BOOL)forBlock;
- (void)finishPick:(NSString *)type;
- (void)cancelTapped;
- (void)closePalette;
- (UIImage *)swatchForCategory:(PSBlockCategory)category;
- (NSString *)paletteTitleForDef:(PSBlockDef *)def;
@end

@implementation PSPaletteViewController

- (instancetype)initWithStudio:(PSStudio *)studio
{
    self = [super initWithStyle:UITableViewStyleGrouped];
    if (self) {
        _studio = studio;
        _categoryOrder = [PSBlockDef categoryOrder];
        _swatches = [NSMutableDictionary dictionary];
        self.title = @"Add Block";
    }
    return self;
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    UIView *background = [[UIView alloc] initWithFrame:self.tableView.bounds];
    background.backgroundColor = [UIColor colorWithPatternImage:[PSTheme patternImage]];
    background.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.tableView.backgroundView = background;
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
                                                                                          target:self
                                                                                          action:@selector(cancelTapped)];
    [PSTheme applyNavigationBar:self.navigationController.navigationBar];
}

- (void)cancelTapped
{
    [self closePalette];
}

- (void)closePalette
{
    UIViewController *presenter = self.navigationController.presentingViewController;
    if (presenter) {
        [presenter dismissViewControllerAnimated:YES completion:nil];
    } else {
        [self dismissViewControllerAnimated:YES completion:nil];
    }
}

- (NSArray *)defsForSection:(NSInteger)section
{
    PSBlockCategory category = (PSBlockCategory)[[self.categoryOrder objectAtIndex:(NSUInteger)section] integerValue];
    return [PSBlockDef defsForCategory:category];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView
{
    return (NSInteger)self.categoryOrder.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section
{
    PSBlockCategory category = (PSBlockCategory)[[self.categoryOrder objectAtIndex:(NSUInteger)section] integerValue];
    return [PSBlockDef nameForCategory:category];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section
{
    NSInteger count = (NSInteger)[self defsForSection:section].count;
    PSBlockCategory category = (PSBlockCategory)[[self.categoryOrder objectAtIndex:(NSUInteger)section] integerValue];
    if (category == PSBlockCategoryVariables) { count += 1; }
    return count;
}

- (BOOL)isNewVariableRow:(NSIndexPath *)indexPath
{
    PSBlockCategory category = (PSBlockCategory)[[self.categoryOrder objectAtIndex:(NSUInteger)indexPath.section] integerValue];
    if (category != PSBlockCategoryVariables) { return NO; }
    return indexPath.row == (NSInteger)[self defsForSection:indexPath.section].count;
}

- (NSString *)paletteTitleForDef:(PSBlockDef *)def
{
    NSMutableString *title = [def.title mutableCopy];
    [title replaceOccurrencesOfString:@"%@" withString:@"…" options:0 range:NSMakeRange(0, title.length)];
    [title replaceOccurrencesOfString:@"%%" withString:@"%" options:0 range:NSMakeRange(0, title.length)];
    return title;
}

- (UIImage *)swatchForCategory:(PSBlockCategory)category
{
    NSNumber *key = @(category);
    UIImage *cached = [self.swatches objectForKey:key];
    if (cached) { return cached; }
    CGSize size = CGSizeMake(16, 16);
    UIGraphicsBeginImageContextWithOptions(size, NO, 0);
    UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(1, 1, 14, 14) cornerRadius:4];
    [[PSTheme categoryColor:category] setFill];
    [path fill];
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    if (image) { [self.swatches setObject:image forKey:key]; }
    return image;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath
{
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"PaletteCell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"PaletteCell"];
        cell.textLabel.font = [UIFont systemFontOfSize:14];
    }

    if ([self isNewVariableRow:indexPath]) {
        cell.textLabel.text = @"New Variable…";
        cell.textLabel.textColor = [PSTheme accentColor];
        cell.imageView.image = nil;
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }

    NSArray *defs = [self defsForSection:indexPath.section];
    PSBlockDef *def = [defs objectAtIndex:(NSUInteger)indexPath.row];
    cell.textLabel.text = [self paletteTitleForDef:def];
    cell.textLabel.textColor = [PSTheme textColor];
    cell.textLabel.numberOfLines = 1;
    cell.imageView.image = [self swatchForCategory:def.category];
    cell.imageView.contentMode = UIViewContentModeScaleAspectFit;
    cell.accessoryType = UITableViewCellAccessoryNone;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath
{
    [tableView deselectRowAtIndexPath:indexPath animated:NO];
    if ([self isNewVariableRow:indexPath]) {
        self.pendingForBlock = NO;
        [self showNewVariableAlertForBlock:NO];
        return;
    }
    NSArray *defs = [self defsForSection:indexPath.section];
    PSBlockDef *def = [defs objectAtIndex:(NSUInteger)indexPath.row];
    BOOL needsVariable = NO;
    for (PSInputDef *input in def.inputs) {
        if (input.kind == PSInputKindVariable) { needsVariable = YES; break; }
    }
    if (needsVariable && self.studio.project.vars.count == 0) {
        [self showNewVariableAlertForBlock:YES];
        self.pendingType = def.type;
        return;
    }
    [self finishPick:def.type];
}

- (void)finishPick:(NSString *)type
{
    if (self.onPick) { self.onPick(type); }
    [self closePalette];
}

- (void)showNewVariableAlertForBlock:(BOOL)forBlock
{
    self.pendingForBlock = forBlock;
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"New Variable"
                                                    message:@"Give the variable a name."
                                                   delegate:self
                                          cancelButtonTitle:@"Cancel"
                                          otherButtonTitles:@"Create", nil];
    alert.alertViewStyle = UIAlertViewStylePlainTextInput;
    alert.tag = 700;
    [alert show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex
{
    if (alertView.tag == 701) {
        if (self.pendingForBlock && self.pendingType) {
            [self showNewVariableAlertForBlock:YES];
        } else {
            [self showNewVariableAlertForBlock:NO];
        }
        return;
    }
    if (alertView.tag != 700) { return; }
    if (buttonIndex != 1) {
        self.pendingType = nil;
        self.pendingForBlock = NO;
        return;
    }
    NSString *name = [[alertView textFieldAtIndex:0] text];
    NSString *created = [self.studio createVariableNamed:name];
    if (!created) {
        UIAlertView *error = [[UIAlertView alloc] initWithTitle:@"Name needed"
                                                        message:@"Type a name for the variable."
                                                       delegate:self
                                              cancelButtonTitle:@"OK"
                                              otherButtonTitles:nil];
        error.tag = 701;
        [error show];
        return;
    }
    [self.tableView reloadData];
    if (self.pendingForBlock && self.pendingType) {
        NSString *type = self.pendingType;
        self.pendingType = nil;
        self.pendingForBlock = NO;
        [self finishPick:type];
    }
}

@end
