#import <Foundation/Foundation.h>

@class PSBlock;

typedef NS_ENUM(NSInteger, PSBlockCategory) {
    PSBlockCategoryEvents = 0,
    PSBlockCategoryMotion,
    PSBlockCategoryLooks,
    PSBlockCategoryControl,
    PSBlockCategoryVariables,
    PSBlockCategorySound
};

typedef NS_ENUM(NSInteger, PSBlockShape) {
    PSBlockShapeStack = 0,
    PSBlockShapeHat,
    PSBlockShapeC
};

typedef NS_ENUM(NSInteger, PSInputKind) {
    PSInputKindText = 0,
    PSInputKindNumber,
    PSInputKindVariable,
    PSInputKindOperator
};

@interface PSInputDef : NSObject

@property (nonatomic, copy) NSString *key;
@property (nonatomic, copy) NSString *label;
@property (nonatomic, assign) PSInputKind kind;
@property (nonatomic, copy) NSString *defaultValue;

+ (instancetype)inputWithKey:(NSString *)key
                       label:(NSString *)label
                        kind:(PSInputKind)kind
                       value:(NSString *)value;

@end

@interface PSBlockDef : NSObject

@property (nonatomic, copy) NSString *type;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) PSBlockCategory category;
@property (nonatomic, assign) PSBlockShape shape;
@property (nonatomic, strong) NSArray *inputs;
@property (nonatomic, assign) BOOL hasElse;

+ (PSBlockDef *)defForType:(NSString *)type;
+ (NSArray *)allDefs;
+ (NSArray *)defsForCategory:(PSBlockCategory)category;
+ (NSArray *)categoryOrder;
+ (NSString *)nameForCategory:(PSBlockCategory)category;

- (NSString *)displayTitleForBlock:(PSBlock *)block;

@end
