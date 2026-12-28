#import "Counter.h"

@interface Counter ()
@property (nonatomic) NSUInteger count;
@end

@implementation Counter

- (void)add {
    self.count++;
}

- (NSString *)text {
    return [NSString stringWithFormat:self.count == 1 ? @"%lu tap" : @"%lu taps", (unsigned long)self.count];
}

@end
