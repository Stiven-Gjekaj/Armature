// A small HTTPS server for the tests. It makes its own keys and certificates
// with mbedTLS, so no key is in git and no certificate goes out of date.

#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, AMTestCertificate) {
    AMTestCertificateGood,       // For localhost, from the authority of the tests.
    AMTestCertificateWrongHost,  // For example.org, from the same authority.
    AMTestCertificateExpired,    // For localhost, but its time is over.
    AMTestCertificateSelfSigned, // For localhost, and it signed itself.
};

@interface AMTLSTestServer : NSObject

@property (nonatomic, readonly) uint16_t port;
// The number of connections that finished the handshake.
@property (atomic, readonly) NSUInteger handshakes;
// The number of requests that the server read after a handshake.
@property (atomic, readonly) NSUInteger requests;

// Gives the app the roots in cacert.pem and the authority of the tests.
// Each test that uses TLS calls this first.
+ (void)useTestRoots;

- (instancetype)initWithCertificate:(AMTestCertificate)certificate;
- (BOOL)start;
- (void)stop;
// The URL of the server with the host "localhost". Each answer is "secret".
- (NSURL *)URL;

@end
