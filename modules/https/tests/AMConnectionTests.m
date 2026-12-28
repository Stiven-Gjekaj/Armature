// The checks of the certificates. Each bad certificate must stop the
// connection before the app sends its request.

#import "AMTest.h"
#import "AMConnection.h"
#import "AMHTTPStream.h"
#import "AMTLSTestServer.h"

// A list of trusted hosts in memory.
@interface AMFixedTrust : AMTrust
@property (nonatomic, copy) NSString *host;
@end

@implementation AMFixedTrust
- (BOOL)isTrusted:(NSString *)host {
    return [host isEqualToString:self.host];
}
@end

static NSData *Read(NSURL *url, AMTrust *trust, NSError **error) {
    AMHTTPStream *stream = [[AMHTTPStream alloc] initWithURL:url headers:nil trust:trust];
    if (![stream open:error]) return nil;
    uint8_t bytes[100];
    NSInteger count = [stream read:bytes length:sizeof(bytes) error:error];
    [stream close];
    return count < 0 ? nil : [NSData dataWithBytes:bytes length:(NSUInteger)count];
}

static void ExpectRefusal(AMTestCertificate certificate, NSString *reason) {
    [AMTLSTestServer useTestRoots];
    AMTLSTestServer *server = [[AMTLSTestServer alloc] initWithCertificate:certificate];
    AM_EXPECT([server start]);
    NSError *error = nil;
    AM_EQUAL(Read([server URL], [AMFixedTrust new], &error), nil);
    AM_EQUAL(error.domain, AMErrorDomain);
    AM_EQUAL_INT(error.code, AMErrorUntrustedHost);
    AM_EQUAL(error.userInfo[AMUntrustedHostKey], @"localhost");
    AM_EXPECT([error.localizedDescription rangeOfString:reason].location != NSNotFound);
    // A small fetch does the same check.
    AM_EQUAL([AMHTTPStream fetch:[server URL] headers:nil finalURL:NULL error:&error], nil);
    AM_EQUAL_INT(error.code, AMErrorUntrustedHost);
    AM_EQUAL_INT(server.requests, 0);
    [server stop];
}

AM_TEST(test_https_accepts_a_good_certificate) {
    [AMTLSTestServer useTestRoots];
    AMTLSTestServer *server = [[AMTLSTestServer alloc] initWithCertificate:AMTestCertificateGood];
    AM_EXPECT([server start]);
    NSError *error = nil;
    NSData *body = Read([server URL], [AMFixedTrust new], &error);
    AM_EQUAL(body, [NSData dataWithBytes:"secret" length:6]);
    AM_EQUAL(error, nil);
    [server stop];
}

AM_TEST(test_https_refuses_a_certificate_of_another_host) {
    ExpectRefusal(AMTestCertificateWrongHost, @"CN");
}

AM_TEST(test_https_refuses_an_expired_certificate) {
    ExpectRefusal(AMTestCertificateExpired, @"expired");
}

AM_TEST(test_https_refuses_a_certificate_with_no_known_authority) {
    ExpectRefusal(AMTestCertificateSelfSigned, @"trusted CA");
}

AM_TEST(test_https_trusts_only_the_host_that_the_user_trusts) {
    [AMTLSTestServer useTestRoots];
    AMTLSTestServer *server = [[AMTLSTestServer alloc] initWithCertificate:AMTestCertificateSelfSigned];
    AM_EXPECT([server start]);
    AMFixedTrust *trust = [AMFixedTrust new];
    trust.host = @"example.org";
    NSError *error = nil;
    AM_EQUAL(Read([server URL], trust, &error), nil);
    AM_EQUAL_INT(error.code, AMErrorUntrustedHost);
    trust.host = @"localhost";
    AM_EXPECT(Read([server URL], trust, NULL) != nil);
    // The connection above saved its TLS session. A connection that resumes
    // the session must do the check again.
    trust.host = nil;
    AM_EQUAL(Read([server URL], trust, &error), nil);
    AM_EQUAL_INT(error.code, AMErrorUntrustedHost);
    AM_EQUAL_INT(server.requests, 1);
    [server stop];
}

AM_TEST(test_https_connects_on_many_threads) {
    [AMTLSTestServer useTestRoots];
    AMTLSTestServer *server = [[AMTLSTestServer alloc] initWithCertificate:AMTestCertificateGood];
    AM_EXPECT([server start]);
    __block int good = 0;
    NSObject *lock = [NSObject new];
    NSURL *url = [server URL];
    dispatch_apply(40, dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^(size_t i) {
        BOOL ok = Read(url, [AMFixedTrust new], NULL).length == 6;
        @synchronized (lock) {
            good += ok;
        }
    });
    AM_EQUAL_INT(good, 40);
    [server stop];
}

// The TLS of iOS 6 cannot speak to this server. It accepts only AES-GCM and
// ChaCha20, and its certificate comes from a new authority.
AM_TEST(test_https_live_speaks_modern_tls) {
    AM_LIVE_ONLY();
    [AMTLSTestServer useTestRoots];
    NSError *error = nil;
    NSData *body = Read([NSURL URLWithString:@"https://www.mozilla.org/robots.txt"], [AMFixedTrust new], &error);
    AM_EXPECT(body.length > 0);
    AM_EQUAL(error, nil);
}

AM_TEST(test_https_live_refuses_bad_servers) {
    AM_LIVE_ONLY();
    [AMTLSTestServer useTestRoots];
    for (NSString *name in @[ @"expired", @"wrong.host", @"self-signed", @"untrusted-root" ]) {
        NSError *error = nil;
        NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"https://%@.badssl.com/", name]];
        AM_EQUAL(Read(url, [AMFixedTrust new], &error), nil);
        if (error.code != AMErrorUntrustedHost) AMTestFail(__FILE__, __LINE__, [name stringByAppendingFormat:@": %@", error]);
    }
}
