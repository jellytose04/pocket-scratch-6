#import "PSBlockEditorViewController.h"
#import "PSStudio.h"
#import "PSModel.h"
#import "PSBlockDefs.h"
#import "PSTheme.h"

@interface PSBlockEditorViewController ()
@property (nonatomic, strong) PSBlock *block;
@property (nonatomic, strong) PSStudio *studio;
@property (nonatomic, strong) PSBlockDef *definition;
@property (nonatomic, copy) NSString *pendingInputKey;
@property (nonatomic, assign) BOOL pendingNumber;
- (void)doneTapped;
- (void)closeEditor;
- (void)deletePressed;
- (void)editTextInput:(PSInputDef *)input;
- (void)chooseVariableForInput:(PSInputDef *)input;
- (void)chooseOperatorForInput:(PSInputDef *)input;
- (void)showNewVariableForInputKey:(NSString *)key;
- (void)setInput:(NSString *)value forKey:(NSString *)key;
- (PSInputDef *)inputAtRow:(NSInteger)row;
- (void)applyTheme;
@end

@implementation PSBlockEditorViewController

- (instancetype)initWithBlock:(PSBlock *)block studio:(PSStudio *)studio
{
    self = [super initWithStyle:UITableViewStyleGrouped];
    if (self) {
        _block = block;
        _studio = studio;
        _definition = [PSBlockDef defForType:block.type];
        self.title = @"Edit Block";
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
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                                                                                           target:self
                                                                                           action:@selector(doneTapped)];
    [self applyTheme];
}

- (void)applyTheme
{
    [PSTheme applyNavigationBar:self.navigationController.navigationBar];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView
{
    return 2;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section
{
    if (section == 0) { return (NSInteger)self.definition.inputs.count; }
    return 1;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section
{
    if (section == 0) { return [self.block displayTitle]; }
    return nil;
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section
{
    if (section == 0) { return @"Tap a value to change it."; }
    return nil;
}

- (PSInputDef *)inputAtRow:(NSInteger)row
{
    if (row < 0 || row >= (NSInteger)self.definition.inputs.count) { return nil; }
    return [self.definition.inputs objectAtIndex:(NSUInteger)row];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath
{
    if (indexPath.section == 1) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"PSDeleteCell"];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"PSDeleteCell"];
        }
        cell.textLabel.text = @"Delete Block";
        cell.textLabel.textColor = [UIColor redColor];
        cell.textLabel.textAlignment = NSTextAlignmentCenter;
        cell.accessoryType = UITableViewCellAccessoryNone;
        return cell;
    }

    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"PSInputCell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"PSInputCell"];
    }
    PSInputDef *input = [self inputAtRow:indexPath.row];
    NSString *value = [self.block.inputs objectForKey:input.key];
    if (!value) { value = @""; }
    if (input.kind == PSInputKindVariable && value.length == 0) { value = @"Choose…"; }
    if (input.kind == PSInputKindText && value.length == 0) { value = @"(empty)"; }
    if (input.kind == PSInputKindNumber && value.length == 0) { value = @"0"; }
    cell.textLabel.text = input.label;
    cell.textLabel.textColor = [PSTheme textColor];
    cell.detailTextLabel.text = value;
    cell.detailTextLabel.textColor = [PSTheme mutedTextColor];
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath
{
    [tableView deselectRowAtIndexPath:indexPath animated:NO];
    if (indexPath.section == 1) {
        [self deletePressed];
        return;
    }
    PSInputDef *input = [self inputAtRow:indexPath.row];
    if (!input) { return; }
    self.pendingInputKey = input.key;
    if (input.kind == PSInputKindVariable) {
        [self chooseVariableForInput:input];
    } else if (input.kind == PSInputKindOperator) {
        [self chooseOperatorForInput:input];
    } else {
        [self editTextInput:input];
    }
}

- (void)editTextInput:(PSInputDef *)input
{
    self.pendingNumber = (input.kind == PSInputKindNumber);
    self.pendingInputKey = input.key;
    NSString *current = [self.block.inputs objectForKey:input.key];
    if (!current) { current = @""; }
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:input.label
                                                    message:nil
                                                   delegate:self
                                          cancelButtonTitle:@"Cancel"
                                          otherButtonTitles:@"OK", nil];
    alert.alertViewStyle = UIAlertViewStylePlainTextInput;
    alert.tag = 800;
    UITextField *field = [alert textFieldAtIndex:0];
    field.text = current;
    if (self.pendingNumber) {
        field.keyboardType = UIKeyboardTypeNumbersAndPunctuation;
    }
    [alert show];
}

- (void)chooseVariableForInput:(PSInputDef *)input
{
    NSArray *names = [[self.studio.project.vars allKeys] sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
    if (names.count == 0) {
        [self showNewVariableForInputKey:input.key];
        return;
    }
    UIActionSheet *sheet = [[UIActionSheet alloc] initWithTitle:@"Choose Variable"
                                                       delegate:self
                                              cancelButtonTitle:nil
                                         destructiveButtonTitle:nil
                                              otherButtonTitles:nil];
    for (NSString *name in names) {
        [sheet addButtonWithTitle:name];
    }
    [sheet addButtonWithTitle:@"New Variable…"];
    NSInteger cancelIndex = [sheet addButtonWithTitle:@"Cancel"];
    sheet.cancelButtonIndex = cancelIndex;
    sheet.tag = 810;
    [sheet showInView:self.view];
}

- (void)chooseOperatorForInput:(PSInputDef *)input
{
    UIActionSheet *sheet = [[UIActionSheet alloc] initWithTitle:@"Condition"
                                                       delegate:self
                                              cancelButtonTitle:@"Cancel"
                                         destructiveButtonTitle:nil
                                              otherButtonTitles:@"<", @">", @"=", nil];
    sheet.tag = 811;
    [sheet showInView:self.view];
}

- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex
{
    if (actionSheet.tag == 810) {
        NSArray *names = [[self.studio.project.vars allKeys] sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
        if (buttonIndex >= 0 && buttonIndex < (NSInteger)names.count) {
            [self setInput:[names objectAtIndex:(NSUInteger)buttonIndex] forKey:self.pendingInputKey];
        } else if (buttonIndex == (NSInteger)names.count) {
            [self showNewVariableForInputKey:self.pendingInputKey];
        }
    } else if (actionSheet.tag == 811) {
        NSArray *operators = @[@"<", @">", @"="];
        if (buttonIndex >= 0 && buttonIndex < (NSInteger)operators.count) {
            [self setInput:[operators objectAtIndex:(NSUInteger)buttonIndex] forKey:self.pendingInputKey];
        }
    }
}

- (void)showNewVariableForInputKey:(NSString *)key
{
    self.pendingInputKey = key;
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"New Variable"
                                                    message:@"Give the variable a name."
                                                   delegate:self
                                          cancelButtonTitle:@"Cancel"
                                          otherButtonTitles:@"Create", nil];
    alert.alertViewStyle = UIAlertViewStylePlainTextInput;
    alert.tag = 802;
    [alert show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex
{
    if (alertView.tag == 800) {
        if (buttonIndex != 1) { return; }
        NSString *value = [[alertView textFieldAtIndex:0] text];
        if (!value) { value = @""; }
        if (self.pendingNumber && value.length == 0) { value = @"0"; }
        [self setInput:value forKey:self.pendingInputKey];
    } else if (alertView.tag == 802) {
        if (buttonIndex != 1) { return; }
        NSString *name = [[alertView textFieldAtIndex:0] text];
        NSString *created = [self.studio createVariableNamed:name];
        if (!created) {
            UIAlertView *error = [[UIAlertView alloc] initWithTitle:@"Name needed"
                                                            message:@"Type a name for the variable."
                                                           delegate:self
                                                  cancelButtonTitle:@"OK"
                                                  otherButtonTitles:nil];
            error.tag = 804;
            [error show];
            return;
        }
        [self setInput:created forKey:self.pendingInputKey];
    } else if (alertView.tag == 804) {
        [self showNewVariableForInputKey:self.pendingInputKey];
    } else if (alertView.tag == 803) {
        if (buttonIndex != 1) { return; }
        if (self.onDelete) { self.onDelete(); }
        [self closeEditor];
    }
}

- (void)setInput:(NSString *)value forKey:(NSString *)key
{
    if (!key) { return; }
    [self.block.inputs setObject:(value ? value : @"") forKey:key];
    [self.studio markChanged];
    [self.tableView reloadData];
}

- (void)deletePressed
{
    PSBlockShape shape = self.definition.shape;
    NSString *message = @"This block will be removed.";
    if (shape == PSBlockShapeHat) {
        message = @"This removes the event and every block below it in the same script.";
    } else if (shape == PSBlockShapeC) {
        message = @"This also removes the blocks inside it.";
    }
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Delete block?"
                                                    message:message
                                                   delegate:self
                                          cancelButtonTitle:@"Cancel"
                                          otherButtonTitles:@"Delete", nil];
    alert.tag = 803;
    [alert show];
}

- (void)doneTapped
{
    [self closeEditor];
}

- (void)closeEditor
{
    UIViewController *presenter = self.navigationController.presentingViewController;
    if (presenter) {
        [presenter dismissViewControllerAnimated:YES completion:nil];
    } else {
        [self dismissViewControllerAnimated:YES completion:nil];
    }
}

@end
