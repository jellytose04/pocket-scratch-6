#import "PSBlockDefs.h"
#import "PSModel.h"

@implementation PSInputDef

+ (instancetype)inputWithKey:(NSString *)key label:(NSString *)label kind:(PSInputKind)kind value:(NSString *)value
{
    PSInputDef *input = [[self alloc] init];
    input.key = key;
    input.label = label;
    input.kind = kind;
    input.defaultValue = value ? value : @"";
    return input;
}

@end

static NSArray *gDefs = nil;
static NSDictionary *gDefMap = nil;

@interface PSBlockDef ()
+ (void)buildDefs;
+ (PSBlockDef *)addDef:(NSString *)type
                 title:(NSString *)title
              category:(PSBlockCategory)category
                 shape:(PSBlockShape)shape
                inputs:(NSArray *)inputs
               hasElse:(BOOL)hasElse;
@end

@implementation PSBlockDef

+ (PSBlockDef *)addDef:(NSString *)type
                 title:(NSString *)title
              category:(PSBlockCategory)category
                 shape:(PSBlockShape)shape
                inputs:(NSArray *)inputs
               hasElse:(BOOL)hasElse
{
    PSBlockDef *def = [[PSBlockDef alloc] init];
    def.type = type;
    def.title = title;
    def.category = category;
    def.shape = shape;
    def.inputs = inputs ? inputs : [NSArray array];
    def.hasElse = hasElse;
    return def;
}

+ (void)buildDefs
{
    if (gDefs) { return; }

    NSMutableArray *defs = [NSMutableArray array];

    /* Events */
    [defs addObject:[self addDef:@"whenFlag" title:@"when green flag clicked"
                        category:PSBlockCategoryEvents shape:PSBlockShapeHat inputs:nil hasElse:NO]];
    [defs addObject:[self addDef:@"whenClicked" title:@"when this sprite clicked"
                        category:PSBlockCategoryEvents shape:PSBlockShapeHat inputs:nil hasElse:NO]];

    /* Motion */
    [defs addObject:[self addDef:@"move" title:@"move %@ steps" category:PSBlockCategoryMotion shape:PSBlockShapeStack
                          inputs:@[[PSInputDef inputWithKey:@"STEPS" label:@"steps" kind:PSInputKindNumber value:@"10"]] hasElse:NO]];
    [defs addObject:[self addDef:@"turn" title:@"turn %@ degrees" category:PSBlockCategoryMotion shape:PSBlockShapeStack
                          inputs:@[[PSInputDef inputWithKey:@"DEG" label:@"degrees" kind:PSInputKindNumber value:@"15"]] hasElse:NO]];
    [defs addObject:[self addDef:@"point" title:@"point in direction %@" category:PSBlockCategoryMotion shape:PSBlockShapeStack
                          inputs:@[[PSInputDef inputWithKey:@"DIR" label:@"direction" kind:PSInputKindNumber value:@"90"]] hasElse:NO]];
    [defs addObject:[self addDef:@"goto" title:@"go to x: %@ y: %@" category:PSBlockCategoryMotion shape:PSBlockShapeStack
                          inputs:@[[PSInputDef inputWithKey:@"X" label:@"x" kind:PSInputKindNumber value:@"0"],
                                   [PSInputDef inputWithKey:@"Y" label:@"y" kind:PSInputKindNumber value:@"0"]] hasElse:NO]];
    [defs addObject:[self addDef:@"changeX" title:@"change x by %@" category:PSBlockCategoryMotion shape:PSBlockShapeStack
                          inputs:@[[PSInputDef inputWithKey:@"VALUE" label:@"x change" kind:PSInputKindNumber value:@"10"]] hasElse:NO]];
    [defs addObject:[self addDef:@"setX" title:@"set x to %@" category:PSBlockCategoryMotion shape:PSBlockShapeStack
                          inputs:@[[PSInputDef inputWithKey:@"VALUE" label:@"x" kind:PSInputKindNumber value:@"0"]] hasElse:NO]];
    [defs addObject:[self addDef:@"changeY" title:@"change y by %@" category:PSBlockCategoryMotion shape:PSBlockShapeStack
                          inputs:@[[PSInputDef inputWithKey:@"VALUE" label:@"y change" kind:PSInputKindNumber value:@"10"]] hasElse:NO]];
    [defs addObject:[self addDef:@"setY" title:@"set y to %@" category:PSBlockCategoryMotion shape:PSBlockShapeStack
                          inputs:@[[PSInputDef inputWithKey:@"VALUE" label:@"y" kind:PSInputKindNumber value:@"0"]] hasElse:NO]];
    [defs addObject:[self addDef:@"bounce" title:@"if on edge, bounce" category:PSBlockCategoryMotion shape:PSBlockShapeStack
                          inputs:nil hasElse:NO]];

    /* Looks */
    [defs addObject:[self addDef:@"say" title:@"say \"%@\"" category:PSBlockCategoryLooks shape:PSBlockShapeStack
                          inputs:@[[PSInputDef inputWithKey:@"MESSAGE" label:@"message" kind:PSInputKindText value:@"Hello!"]] hasElse:NO]];
    [defs addObject:[self addDef:@"sayVar" title:@"say %@" category:PSBlockCategoryLooks shape:PSBlockShapeStack
                          inputs:@[[PSInputDef inputWithKey:@"VAR" label:@"variable" kind:PSInputKindVariable value:@""]] hasElse:NO]];
    [defs addObject:[self addDef:@"think" title:@"think \"%@\"" category:PSBlockCategoryLooks shape:PSBlockShapeStack
                          inputs:@[[PSInputDef inputWithKey:@"MESSAGE" label:@"thought" kind:PSInputKindText value:@"Hmm..."]] hasElse:NO]];
    [defs addObject:[self addDef:@"show" title:@"show" category:PSBlockCategoryLooks shape:PSBlockShapeStack
                          inputs:nil hasElse:NO]];
    [defs addObject:[self addDef:@"hide" title:@"hide" category:PSBlockCategoryLooks shape:PSBlockShapeStack
                          inputs:nil hasElse:NO]];
    [defs addObject:[self addDef:@"setSize" title:@"set size to %@%%" category:PSBlockCategoryLooks shape:PSBlockShapeStack
                          inputs:@[[PSInputDef inputWithKey:@"SIZE" label:@"size" kind:PSInputKindNumber value:@"100"]] hasElse:NO]];

    /* Control */
    [defs addObject:[self addDef:@"wait" title:@"wait %@ seconds" category:PSBlockCategoryControl shape:PSBlockShapeStack
                          inputs:@[[PSInputDef inputWithKey:@"SECS" label:@"seconds" kind:PSInputKindNumber value:@"1"]] hasElse:NO]];
    [defs addObject:[self addDef:@"repeat" title:@"repeat %@" category:PSBlockCategoryControl shape:PSBlockShapeC
                          inputs:@[[PSInputDef inputWithKey:@"TIMES" label:@"times" kind:PSInputKindNumber value:@"10"]] hasElse:NO]];
    [defs addObject:[self addDef:@"forever" title:@"forever" category:PSBlockCategoryControl shape:PSBlockShapeC
                          inputs:nil hasElse:NO]];
    [defs addObject:[self addDef:@"if" title:@"if %@ %@ %@" category:PSBlockCategoryControl shape:PSBlockShapeC
                          inputs:@[[PSInputDef inputWithKey:@"VAR" label:@"variable" kind:PSInputKindVariable value:@""],
                                   [PSInputDef inputWithKey:@"OP" label:@"operator" kind:PSInputKindOperator value:@">"],
                                   [PSInputDef inputWithKey:@"VALUE" label:@"value" kind:PSInputKindNumber value:@"0"]] hasElse:NO]];
    [defs addObject:[self addDef:@"ifElse" title:@"if %@ %@ %@" category:PSBlockCategoryControl shape:PSBlockShapeC
                          inputs:@[[PSInputDef inputWithKey:@"VAR" label:@"variable" kind:PSInputKindVariable value:@""],
                                   [PSInputDef inputWithKey:@"OP" label:@"operator" kind:PSInputKindOperator value:@">"],
                                   [PSInputDef inputWithKey:@"VALUE" label:@"value" kind:PSInputKindNumber value:@"0"]] hasElse:YES]];
    [defs addObject:[self addDef:@"stopAll" title:@"stop all" category:PSBlockCategoryControl shape:PSBlockShapeStack
                          inputs:nil hasElse:NO]];
    [defs addObject:[self addDef:@"stopScript" title:@"stop this script" category:PSBlockCategoryControl shape:PSBlockShapeStack
                          inputs:nil hasElse:NO]];

    /* Variables */
    [defs addObject:[self addDef:@"setVar" title:@"set %@ to %@" category:PSBlockCategoryVariables shape:PSBlockShapeStack
                          inputs:@[[PSInputDef inputWithKey:@"VAR" label:@"variable" kind:PSInputKindVariable value:@""],
                                   [PSInputDef inputWithKey:@"VALUE" label:@"value" kind:PSInputKindNumber value:@"0"]] hasElse:NO]];
    [defs addObject:[self addDef:@"changeVar" title:@"change %@ by %@" category:PSBlockCategoryVariables shape:PSBlockShapeStack
                          inputs:@[[PSInputDef inputWithKey:@"VAR" label:@"variable" kind:PSInputKindVariable value:@""],
                                   [PSInputDef inputWithKey:@"VALUE" label:@"amount" kind:PSInputKindNumber value:@"1"]] hasElse:NO]];

    /* Sound */
    [defs addObject:[self addDef:@"beep" title:@"beep" category:PSBlockCategorySound shape:PSBlockShapeStack
                          inputs:nil hasElse:NO]];
    [defs addObject:[self addDef:@"pop" title:@"pop" category:PSBlockCategorySound shape:PSBlockShapeStack
                          inputs:nil hasElse:NO]];

    gDefs = [defs copy];
    NSMutableDictionary *map = [NSMutableDictionary dictionary];
    for (PSBlockDef *def in gDefs) {
        [map setObject:def forKey:def.type];
    }
    gDefMap = [map copy];
}

+ (PSBlockDef *)defForType:(NSString *)type
{
    [self buildDefs];
    if (!type) { return nil; }
    return [gDefMap objectForKey:type];
}

+ (NSArray *)allDefs
{
    [self buildDefs];
    return gDefs;
}

+ (NSArray *)defsForCategory:(PSBlockCategory)category
{
    NSMutableArray *result = [NSMutableArray array];
    for (PSBlockDef *def in [self allDefs]) {
        if (def.category == category) { [result addObject:def]; }
    }
    return result;
}

+ (NSArray *)categoryOrder
{
    return @[@(PSBlockCategoryEvents), @(PSBlockCategoryMotion), @(PSBlockCategoryLooks),
             @(PSBlockCategoryControl), @(PSBlockCategoryVariables), @(PSBlockCategorySound)];
}

+ (NSString *)nameForCategory:(PSBlockCategory)category
{
    switch (category) {
        case PSBlockCategoryEvents: return @"Events";
        case PSBlockCategoryMotion: return @"Motion";
        case PSBlockCategoryLooks: return @"Looks";
        case PSBlockCategoryControl: return @"Control";
        case PSBlockCategoryVariables: return @"Variables";
        case PSBlockCategorySound: return @"Sound";
    }
    return @"Blocks";
}

- (NSString *)displayTitleForBlock:(PSBlock *)block
{
    if (!block) { return self.title; }
    NSMutableArray *values = [NSMutableArray array];
    for (PSInputDef *input in self.inputs) {
        id value = [block.inputs objectForKey:input.key];
        NSString *text = value ? [value description] : input.defaultValue;
        if (input.kind == PSInputKindVariable && text.length == 0) {
            text = @"?";
        }
        if (text.length == 0) {
            text = (input.kind == PSInputKindNumber) ? @"0" : @"";
        }
        [values addObject:text];
    }
    NSMutableString *result = [NSMutableString string];
    NSUInteger valueIndex = 0;
    NSUInteger i;
    for (i = 0; i < self.title.length; i++) {
        unichar c = [self.title characterAtIndex:i];
        if (c == '%' && i + 1 < self.title.length) {
            unichar next = [self.title characterAtIndex:i + 1];
            if (next == '@') {
                if (valueIndex < values.count) {
                    [result appendString:[values objectAtIndex:valueIndex]];
                }
                valueIndex += 1;
                i += 1;
                continue;
            }
            if (next == '%') {
                [result appendString:@"%"];
                i += 1;
                continue;
            }
        }
        [result appendFormat:@"%C", c];
    }
    return result;
}

@end
