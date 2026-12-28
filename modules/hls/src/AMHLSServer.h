// A small HTTP server on 127.0.0.1 for the HLS player of the system.
// iOS 6 does not play HLS from a file URL, so the app serves it here.
// A path is /<session>/<file>. The source of the session gives the file.

#import <Foundation/Foundation.h>

// The source of an HLS stream for AMHLSServer.
@protocol AMHLSSource <NSObject>
// Gives a file of the stream. path is the part of the URL after the
// session, for example "index.m3u8" or "v1/4.ts". status gets 200, 404 for
// a path that does not exist, or 502 for a file that did not load. It can
// block. It runs on a background thread, and two calls can run at one time.
- (NSData *)dataForPath:(NSString *)path contentType:(NSString **)contentType status:(NSInteger *)status;
@end

@interface AMHLSServer : NSObject

@property (nonatomic, readonly) uint16_t port;

+ (instancetype)shared;

// Opens the socket on a free port. Returns NO if it cannot.
- (BOOL)start:(NSError **)error;
- (void)stop;

// Adds a source and returns the URL of its playlist.
- (NSURL *)addSource:(id<AMHLSSource>)source;
// The server does not remove a source by itself.
- (void)removeSource:(id<AMHLSSource>)source;

@end
