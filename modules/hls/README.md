# hls

A small HTTP server on 127.0.0.1 for the HLS player of iOS 6.

iOS 6 does not play HLS from a file URL. So the app makes the playlist and the
segments itself, and the player reads them from this server.

## Use

A source gives each file of one stream:

    #import "AMHLSServer.h"

    @interface Film : NSObject <AMHLSSource>
    @end

    @implementation Film
    - (NSData *)dataForPath:(NSString *)path contentType:(NSString **)contentType status:(NSInteger *)status {
        *status = 200;
        if ([path isEqualToString:@"index.m3u8"]) {
            *contentType = @"application/vnd.apple.mpegurl";
            return [self playlist];
        }
        *contentType = @"video/mp2t";
        NSData *segment = [self segmentAtIndex:path.integerValue];
        if (!segment) *status = 502;
        return segment;
    }
    @end

Start the server, and give the URL to the player:

    [[AMHLSServer shared] start:&error];
    NSURL *url = [[AMHLSServer shared] addSource:film];
    MPMoviePlayerController *player = [[MPMoviePlayerController alloc] initWithContentURL:url];

Call `removeSource:` when the player stops. The server keeps each source until
then.

## Limits

- Each other app on the phone can also read from 127.0.0.1.
- The server does not answer Range requests.
- iOS closes the socket of an app that it suspends. Start the server again
  when the app comes back, and make a new URL.

## Tests

    tools/module-test.sh hls

## Licenses

The module has only code of the kit: GPL-3.0-or-later.
