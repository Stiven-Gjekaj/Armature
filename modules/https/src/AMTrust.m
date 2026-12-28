#import "AMTrust.h"

NSString *const AMErrorDomain = @"AMHTTPS";
NSString *const AMUntrustedHostKey = @"AMUntrustedHost";

static NSString *const AMTrustedHostsKey = @"AMTrustedHosts";

NSError *AMMakeError(AMErrorCode code, NSString *text) {
    return [NSError errorWithDomain:AMErrorDomain code:code userInfo:@{ NSLocalizedDescriptionKey: text ?: @"" }];
}

@interface AMTrust ()
@property (nonatomic, strong) NSUserDefaults *defaults;
@end

@implementation AMTrust

+ (instancetype)shared {
    static AMTrust *shared;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ shared = [[AMTrust alloc] initWithDefaults:[NSUserDefaults standardUserDefaults]]; });
    return shared;
}

- (instancetype)initWithDefaults:(NSUserDefaults *)defaults {
    if ((self = [super init])) _defaults = defaults;
    return self;
}

- (NSArray *)hosts {
    @synchronized (self) {
        return [self.defaults arrayForKey:AMTrustedHostsKey] ?: @[];
    }
}

- (BOOL)isTrusted:(NSString *)host {
    return host.length && [[self hosts] containsObject:host.lowercaseString];
}

- (void)trustHost:(NSString *)host {
    if (!host.length || [self isTrusted:host]) return;
    @synchronized (self) {
        NSArray *hosts = [[self.defaults arrayForKey:AMTrustedHostsKey] ?: @[] arrayByAddingObject:host.lowercaseString];
        [self.defaults setObject:hosts forKey:AMTrustedHostsKey];
    }
}

- (void)forgetHost:(NSString *)host {
    @synchronized (self) {
        NSMutableArray *hosts = [[self.defaults arrayForKey:AMTrustedHostsKey] mutableCopy];
        [hosts removeObject:host.lowercaseString];
        [self.defaults setObject:hosts ?: @[] forKey:AMTrustedHostsKey];
    }
}

@end
