#import <Foundation/Foundation.h>

@interface PSBlock : NSObject <NSCoding>

@property (nonatomic, copy) NSString *type;
@property (nonatomic, strong) NSMutableDictionary *inputs;
@property (nonatomic, strong) NSMutableArray *branch;
@property (nonatomic, strong) NSMutableArray *branch2;

+ (instancetype)blockWithType:(NSString *)type;
- (NSString *)displayTitle;

@end

@interface PSSprite : NSObject <NSCoding>

@property (nonatomic, copy) NSString *spriteId;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *shape;
@property (nonatomic, assign) double x;
@property (nonatomic, assign) double y;
@property (nonatomic, assign) double direction;
@property (nonatomic, assign) double size;
@property (nonatomic, assign) BOOL visible;
@property (nonatomic, strong) NSMutableArray *blocks;

/* Not saved. Used by the stage while a project runs. */
@property (nonatomic, copy) NSString *sayText;
@property (nonatomic, assign) BOOL sayIsThink;

+ (instancetype)spriteWithShape:(NSString *)shape name:(NSString *)name;
- (double)radius;

@end

@interface PSProject : NSObject <NSCoding>

@property (nonatomic, copy) NSString *name;
@property (nonatomic, strong) NSMutableArray *sprites;
@property (nonatomic, strong) NSMutableDictionary *vars;
@property (nonatomic, assign) NSInteger currentSpriteIndex;

+ (instancetype)demoProject;
+ (instancetype)blankProject;
- (PSSprite *)currentSprite;
- (void)repair;

@end
