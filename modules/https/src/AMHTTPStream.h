// Reads one HTTP or HTTPS resource as a stream of bytes, with seek.
//
// One connection reads ahead from the read position. A seek to a far
// position starts a new connection with a Range header. When the connection
// is far ahead of the reader, it stops, and it starts again later.
// The read methods block. Do not call them on the main thread.

#import <Foundation/Foundation.h>
#import "AMTrust.h"

@interface AMHTTPStream : NSObject

@property (nonatomic, readonly) NSURL *URL;
// The URL after redirects. Relative links in a playlist use it.
@property (nonatomic, readonly) NSURL *finalURL;
// -1 when the server does not give a length.
@property (nonatomic, readonly) int64_t length;
// YES when the server accepts Range requests.
@property (nonatomic, readonly) BOOL seekable;
@property (nonatomic, readonly) NSString *contentType;
@property (nonatomic, readonly) int64_t position;

// Seconds that a read waits for new bytes before it fails. The default is 30.
@property (nonatomic) NSTimeInterval timeout;

// The headers replace the default headers with the same name. They also go
// with each redirect. Authorization and Cookie do not go to another host, and
// they do not go from https to http.
- (instancetype)initWithURL:(NSURL *)url headers:(NSDictionary *)headers;
- (instancetype)initWithURL:(NSURL *)url headers:(NSDictionary *)headers trust:(AMTrust *)trust;

// Connects and waits for the response head.
- (BOOL)open:(NSError **)error;

// Returns the number of bytes read, 0 at the end, or -1 on an error.
- (NSInteger)read:(uint8_t *)bytes length:(NSUInteger)length error:(NSError **)error;

- (BOOL)seekTo:(int64_t)offset error:(NSError **)error;

// Stops the connection. A read that waits returns -1.
- (void)close;

// Reads the full resource. It is for small files, for example a playlist.
// After a connection or TLS error it tries one more time. After an HTTP
// status error it does not. A host that fails two fetches in a row fails at
// once for the next 2 minutes.
+ (NSData *)fetch:(NSURL *)url headers:(NSDictionary *)headers finalURL:(NSURL **)finalURL error:(NSError **)error;

// Tests start with no failed hosts.
+ (void)forgetFailedHosts;

@end

// The User-Agent header of each request. The default is the name and the
// version of the app. Call this before the first request.
void AMSetUserAgent(NSString *userAgent);
