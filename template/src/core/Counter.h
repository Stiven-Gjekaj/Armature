// Counts the taps on the button. It is an example for src/core/: code with no
// UIKit, so that its tests operate on the Mac.

#import <Foundation/Foundation.h>

@interface Counter : NSObject

@property (nonatomic, readonly) NSUInteger count;

- (void)add;
// For example "1 tap" or "2 taps".
- (NSString *)text;

@end
