#import "AMTest.h"
#import "AMTrust.h"

// User defaults in memory, so that the tests do not change the real ones.
@interface AMMemoryDefaults : NSUserDefaults
@property (nonatomic, strong) NSMutableDictionary *values;
@end

@implementation AMMemoryDefaults

- (id)objectForKey:(NSString *)key {
    return self.values[key];
}

- (NSArray *)arrayForKey:(NSString *)key {
    id value = self.values[key];
    return [value isKindOfClass:[NSArray class]] ? value : nil;
}

- (void)setObject:(id)value forKey:(NSString *)key {
    if (!self.values) self.values = [NSMutableDictionary dictionary];
    if (value) self.values[key] = value;
    else [self.values removeObjectForKey:key];
}

@end

AM_TEST(test_https_trust_keeps_hosts_in_lower_case) {
    AMTrust *trust = [[AMTrust alloc] initWithDefaults:[AMMemoryDefaults new]];
    AM_EXPECT(![trust isTrusted:@"example.org"]);
    [trust trustHost:@"Example.ORG"];
    [trust trustHost:@"example.org"];
    AM_EXPECT([trust isTrusted:@"EXAMPLE.org"]);
    AM_EQUAL_INT([trust hosts].count, 1);
    [trust forgetHost:@"example.org"];
    AM_EXPECT(![trust isTrusted:@"example.org"]);
}

AM_TEST(test_https_trust_refuses_an_empty_host) {
    AMTrust *trust = [[AMTrust alloc] initWithDefaults:[AMMemoryDefaults new]];
    [trust trustHost:@""];
    AM_EQUAL_INT([trust hosts].count, 0);
    AM_EXPECT(![trust isTrusted:@""]);
}
