// The hosts that the user trusts although their certificate fails the check
// of the app, for example a certificate that the host signed itself. The app
// asks the user one time for each host. It never trusts all hosts.
// The list holds the host, not the certificate. So the app also accepts a
// later certificate of a host in the list.

#import <Foundation/Foundation.h>

extern NSString *const AMErrorDomain;

typedef NS_ENUM(NSInteger, AMErrorCode) {
    AMErrorUntrustedHost = 1,  // userInfo[AMUntrustedHostKey] has the host.
    AMErrorHTTPStatus = 2,
    AMErrorTimeout = 3,
    AMErrorConnection = 4,  // The connection, the TLS, or the answer is bad.
    AMErrorCancelled = 5,
};

extern NSString *const AMUntrustedHostKey;

NSError *AMMakeError(AMErrorCode code, NSString *text);

@interface AMTrust : NSObject

+ (instancetype)shared;

// Tests give their own defaults, so that they do not change the real ones.
- (instancetype)initWithDefaults:(NSUserDefaults *)defaults;

- (BOOL)isTrusted:(NSString *)host;
- (void)trustHost:(NSString *)host;
- (void)forgetHost:(NSString *)host;
- (NSArray *)hosts;

@end
