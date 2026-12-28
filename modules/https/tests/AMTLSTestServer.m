#define MBEDTLS_USER_CONFIG_FILE "am_mbedtls_config.h"
#import "AMTLSTestServer.h"
#import "AMConnection.h"
#import "AMTest.h"
#include <netinet/in.h>
#include <sys/socket.h>
#include <unistd.h>
#include "mbedtls/ctr_drbg.h"
#include "mbedtls/ecp.h"
#include "mbedtls/entropy.h"
#include "mbedtls/ssl.h"
#include "mbedtls/ssl_cache.h"
#include "mbedtls/x509_crt.h"
#include "psa/crypto.h"

static mbedtls_entropy_context Entropy;
static mbedtls_ctr_drbg_context Random;

static void Check(int result, const char *what) {
    if (result >= 0) return;
    fprintf(stderr, "AMTLSTestServer: %s gives -0x%04x\n", what, -result);
    abort();
}

static void SetUp(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        Check(psa_crypto_init() == PSA_SUCCESS ? 0 : -1, "psa_crypto_init");
        mbedtls_entropy_init(&Entropy);
        mbedtls_ctr_drbg_init(&Random);
        Check(mbedtls_ctr_drbg_seed(&Random, mbedtls_entropy_func, &Entropy, NULL, 0), "seed");
    });
}

static mbedtls_pk_context *MakeKey(void) {
    mbedtls_pk_context *key = calloc(1, sizeof(*key));
    mbedtls_pk_init(key);
    Check(mbedtls_pk_setup(key, mbedtls_pk_info_from_type(MBEDTLS_PK_ECKEY)), "pk_setup");
    Check(mbedtls_ecp_gen_key(MBEDTLS_ECP_DP_SECP256R1, mbedtls_pk_ec(*key), mbedtls_ctr_drbg_random, &Random), "gen_key");
    return key;
}

static NSString *Time(NSTimeInterval fromNow) {
    NSDateFormatter *formatter = [NSDateFormatter new];
    formatter.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
    formatter.timeZone = [NSTimeZone timeZoneForSecondsFromGMT:0];
    formatter.dateFormat = @"yyyyMMddHHmmss";
    return [formatter stringFromDate:[NSDate dateWithTimeIntervalSinceNow:fromNow]];
}

// Makes a certificate as PEM text.
static NSData *MakeCertificate(mbedtls_pk_context *key, NSString *host, mbedtls_pk_context *issuerKey,
                               NSString *issuer, BOOL authority, NSTimeInterval end) {
    mbedtls_x509write_cert writer;
    mbedtls_x509write_crt_init(&writer);
    mbedtls_x509write_crt_set_version(&writer, MBEDTLS_X509_CRT_VERSION_3);
    mbedtls_x509write_crt_set_md_alg(&writer, MBEDTLS_MD_SHA256);
    mbedtls_x509write_crt_set_subject_key(&writer, key);
    mbedtls_x509write_crt_set_issuer_key(&writer, issuerKey);
    NSString *subject = [@"CN=" stringByAppendingString:host];
    Check(mbedtls_x509write_crt_set_subject_name(&writer, subject.UTF8String), "subject");
    Check(mbedtls_x509write_crt_set_issuer_name(&writer, [@"CN=" stringByAppendingString:issuer].UTF8String), "issuer");
    unsigned char serial[8];
    arc4random_buf(serial, sizeof(serial));
    serial[0] = (serial[0] & 0x7f) | 1;
    Check(mbedtls_x509write_crt_set_serial_raw(&writer, serial, sizeof(serial)), "serial");
    NSTimeInterval day = 24 * 3600;
    Check(mbedtls_x509write_crt_set_validity(&writer, Time(-10 * day).UTF8String, Time(end).UTF8String), "validity");
    Check(mbedtls_x509write_crt_set_basic_constraints(&writer, authority, -1), "constraints");
    unsigned char pem[4096];
    Check(mbedtls_x509write_crt_pem(&writer, pem, sizeof(pem), mbedtls_ctr_drbg_random, &Random), "pem");
    mbedtls_x509write_crt_free(&writer);
    return [NSData dataWithBytes:pem length:strlen((char *)pem)];
}

static NSString *const AuthorityName = @"Armature Test Authority";

static mbedtls_pk_context *AuthorityKey(void) {
    static mbedtls_pk_context *key;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ key = MakeKey(); });
    return key;
}

@interface AMTLSTestServer () {
    mbedtls_ssl_config _config;
    mbedtls_ssl_cache_context _cache;
    mbedtls_x509_crt _certificate;
    mbedtls_pk_context *_key;
}
@property (nonatomic) uint16_t port;
@property (nonatomic) int listenSocket;
@property (atomic) NSUInteger handshakes;
@property (atomic) NSUInteger requests;
@end

@implementation AMTLSTestServer

+ (void)useTestRoots {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        SetUp();
        NSString *file = [[NSBundle mainBundle] pathForResource:@"cacert" ofType:@"pem"];
        NSMutableData *roots = [NSMutableData dataWithContentsOfFile:file];
        [roots appendData:MakeCertificate(AuthorityKey(), AuthorityName, AuthorityKey(), AuthorityName, YES, 24 * 3600)];
        NSString *path = [AMTestTemporaryDirectory() stringByAppendingPathComponent:@"roots.pem"];
        [roots writeToFile:path atomically:YES];
        AMSetCertificateFile(path);
    });
}

- (instancetype)initWithCertificate:(AMTestCertificate)certificate {
    if ((self = [super init])) {
        SetUp();
        _listenSocket = -1;
        _key = MakeKey();
        BOOL own = certificate == AMTestCertificateSelfSigned;
        NSString *host = certificate == AMTestCertificateWrongHost ? @"example.org" : @"localhost";
        NSTimeInterval end = certificate == AMTestCertificateExpired ? -3600 : 24 * 3600;
        NSData *pem = MakeCertificate(_key, host, own ? _key : AuthorityKey(), own ? host : AuthorityName, NO, end);
        mbedtls_x509_crt_init(&_certificate);
        // The length includes the null byte at the end of the text.
        NSMutableData *text = [pem mutableCopy];
        [text appendBytes:"" length:1];
        Check(mbedtls_x509_crt_parse(&_certificate, text.bytes, text.length), "crt_parse");
        mbedtls_ssl_config_init(&_config);
        mbedtls_ssl_cache_init(&_cache);
        Check(mbedtls_ssl_config_defaults(&_config, MBEDTLS_SSL_IS_SERVER, MBEDTLS_SSL_TRANSPORT_STREAM,
                                          MBEDTLS_SSL_PRESET_DEFAULT), "config");
        mbedtls_ssl_conf_rng(&_config, mbedtls_ctr_drbg_random, &Random);
        mbedtls_ssl_conf_session_cache(&_config, &_cache, mbedtls_ssl_cache_get, mbedtls_ssl_cache_set);
        Check(mbedtls_ssl_conf_own_cert(&_config, &_certificate, _key), "own_cert");
    }
    return self;
}

- (BOOL)start {
    int fd = socket(AF_INET, SOCK_STREAM, 0);
    struct sockaddr_in address;
    memset(&address, 0, sizeof(address));
    address.sin_len = sizeof(address);
    address.sin_family = AF_INET;
    address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    socklen_t length = sizeof(address);
    if (bind(fd, (struct sockaddr *)&address, sizeof(address)) != 0 || listen(fd, 16) != 0 ||
        getsockname(fd, (struct sockaddr *)&address, &length) != 0) {
        close(fd);
        return NO;
    }
    self.listenSocket = fd;
    self.port = ntohs(address.sin_port);
    [NSThread detachNewThreadSelector:@selector(acceptLoop:) toTarget:self withObject:@(fd)];
    return YES;
}

- (void)stop {
    int fd = self.listenSocket;
    self.listenSocket = -1;
    if (fd >= 0) {
        shutdown(fd, SHUT_RDWR);
        close(fd);
    }
}

- (NSURL *)URL {
    return [NSURL URLWithString:[NSString stringWithFormat:@"https://localhost:%u/", self.port]];
}

- (void)acceptLoop:(NSNumber *)listener {
    while (YES) {
        int client = accept(listener.intValue, NULL, NULL);
        if (client < 0) return;
        int on = 1;
        setsockopt(client, SOL_SOCKET, SO_NOSIGPIPE, &on, sizeof(on));
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{ [self answer:client]; });
    }
}

static int Send(void *context, const unsigned char *bytes, size_t length) {
    ssize_t count = send(*(int *)context, bytes, length, 0);
    return count < 0 ? MBEDTLS_ERR_SSL_INTERNAL_ERROR : (int)count;
}

static int Receive(void *context, unsigned char *bytes, size_t length) {
    ssize_t count = recv(*(int *)context, bytes, length, 0);
    return count < 0 ? MBEDTLS_ERR_SSL_INTERNAL_ERROR : (int)count;
}

- (void)answer:(int)client {
    @autoreleasepool {
        int fd = client;
        mbedtls_ssl_context ssl;
        mbedtls_ssl_init(&ssl);
        Check(mbedtls_ssl_setup(&ssl, &_config), "ssl_setup");
        mbedtls_ssl_set_bio(&ssl, &fd, Send, Receive, NULL);
        if (mbedtls_ssl_handshake(&ssl) == 0) {
            @synchronized (self) {
                self.handshakes++;
            }
            unsigned char request[4096];
            if (mbedtls_ssl_read(&ssl, request, sizeof(request)) > 0) {
                @synchronized (self) {
                    self.requests++;
                }
                const char *answer = "HTTP/1.1 200 OK\r\nContent-Length: 6\r\nConnection: close\r\n\r\nsecret";
                mbedtls_ssl_write(&ssl, (const unsigned char *)answer, strlen(answer));
                mbedtls_ssl_close_notify(&ssl);
            }
        }
        mbedtls_ssl_free(&ssl);
        close(fd);
    }
}

@end
