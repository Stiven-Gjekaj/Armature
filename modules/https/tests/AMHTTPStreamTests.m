#import "AMTest.h"
#import "AMHTTPStream.h"
#import "AMTestServer.h"

static NSData *ReadAll(AMHTTPStream *stream, NSUInteger chunk) {
    NSMutableData *data = [NSMutableData data];
    uint8_t *buffer = malloc(chunk);
    while (YES) {
        NSInteger count = [stream read:buffer length:chunk error:NULL];
        if (count <= 0) break;
        [data appendBytes:buffer length:(NSUInteger)count];
    }
    free(buffer);
    return data;
}

AM_TEST(test_https_stream_reads_a_full_file_and_knows_its_length) {
    AMTestServer *server = [AMTestServer new];
    AM_EXPECT([server start]);
    NSData *body = AMTestPattern(3 * 1024 * 1024 + 17);
    NSURL *url = [server serve:body at:@"/a.mkv" type:@"video/x-matroska"];
    AMHTTPStream *stream = [[AMHTTPStream alloc] initWithURL:url headers:nil];
    AM_EXPECT([stream open:NULL]);
    AM_EQUAL_INT(stream.length, body.length);
    AM_EXPECT(stream.seekable);
    AM_EQUAL(stream.contentType, @"video/x-matroska");
    AM_EXPECT([ReadAll(stream, 100000) isEqualToData:body]);
    [stream close];
    [server stop];
}

AM_TEST(test_https_stream_seeks_far_and_near) {
    AMTestServer *server = [AMTestServer new];
    [server start];
    NSData *body = AMTestPattern(4 * 1024 * 1024);
    NSURL *url = [server serve:body at:@"/b.mp4" type:@"video/mp4"];
    AMHTTPStream *stream = [[AMHTTPStream alloc] initWithURL:url headers:nil];
    AM_EXPECT([stream open:NULL]);
    uint8_t bytes[1000];
    int64_t offsets[] = {3000000, 3000500, 10, 2000000, 4 * 1024 * 1024 - 400};
    for (int i = 0; i < 5; i++) {
        AM_EXPECT([stream seekTo:offsets[i] error:NULL]);
        NSInteger count = [stream read:bytes length:sizeof(bytes) error:NULL];
        AM_EXPECT(count > 0);
        AM_EXPECT(memcmp(bytes, (const uint8_t *)body.bytes + offsets[i], (size_t)count) == 0);
    }
    [stream seekTo:body.length error:NULL];
    AM_EQUAL_INT([stream read:bytes length:sizeof(bytes) error:NULL], 0);
    [stream close];
    [server stop];
}

AM_TEST(test_https_stream_sends_the_headers_also_after_a_redirect) {
    AMTestServer *server = [AMTestServer new];
    [server start];
    NSURL *target = [server serve:AMTestPattern(1000) at:@"/c.ts" type:@"video/mp2t"];
    NSURL *url = [server redirect:@"/go" to:target.absoluteString];
    AMHTTPStream *stream = [[AMHTTPStream alloc] initWithURL:url headers:@{ @"Referer": @"https://example.org/" }];
    AM_EXPECT([stream open:NULL]);
    AM_EQUAL(server.lastHeaders[@"referer"], @"https://example.org/");
    AM_EQUAL(stream.finalURL.path, @"/c.ts");
    [stream close];
    [server stop];
}

AM_TEST(test_https_stream_seeks_when_the_server_ignores_ranges) {
    AMTestServer *server = [AMTestServer new];
    server.acceptsRanges = NO;
    [server start];
    NSData *body = AMTestPattern(2 * 1024 * 1024);
    NSURL *url = [server serve:body at:@"/d.ts" type:@"video/mp2t"];
    AMHTTPStream *stream = [[AMHTTPStream alloc] initWithURL:url headers:nil];
    AM_EXPECT([stream open:NULL]);
    // A seek starts again from the start of the file, so it still works.
    AM_EXPECT(stream.seekable);
    uint8_t bytes[100];
    int64_t offsets[] = {1500000, 100, 1900000};
    for (int i = 0; i < 3; i++) {
        [stream seekTo:offsets[i] error:NULL];
        NSInteger count = [stream read:bytes length:sizeof(bytes) error:NULL];
        AM_EQUAL_INT(count, 100);
        AM_EXPECT(memcmp(bytes, (const uint8_t *)body.bytes + offsets[i], 100) == 0);
    }
    [stream close];
    [server stop];
}

AM_TEST(test_https_stream_reports_an_http_error) {
    AMTestServer *server = [AMTestServer new];
    [server start];
    NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"http://127.0.0.1:%u/none", server.port]];
    NSError *error = nil;
    AM_EXPECT(![[[AMHTTPStream alloc] initWithURL:url headers:nil] open:&error]);
    AM_EQUAL_INT(error.code, AMErrorHTTPStatus);
    [server stop];
}

AM_TEST(test_https_fetch_reads_a_small_file) {
    AMTestServer *server = [AMTestServer new];
    [server start];
    NSData *body = [@"#EXTM3U\n" dataUsingEncoding:NSUTF8StringEncoding];
    NSURL *url = [server serve:body at:@"/list.m3u" type:@"audio/x-mpegurl"];
    NSURL *final = nil;
    AM_EQUAL([AMHTTPStream fetch:url headers:nil finalURL:&final error:NULL], body);
    AM_EQUAL(final, url);
    [server stop];
}

AM_TEST(test_https_stream_reads_a_chunked_body) {
    AMTestServer *server = [AMTestServer new];
    server.chunked = YES;
    [server start];
    NSData *body = AMTestPattern(25500);
    NSURL *url = [server serve:body at:@"/addon.json" type:@"application/json"];
    AM_EQUAL([AMHTTPStream fetch:url headers:nil finalURL:NULL error:NULL], body);
    [server stop];
}

AM_TEST(test_https_stream_asks_for_a_range_from_the_start) {
    AMTestServer *server = [AMTestServer new];
    [server start];
    NSURL *url = [server serve:AMTestPattern(5000) at:@"/e.mp4" type:@"video/mp4"];
    AMHTTPStream *stream = [[AMHTTPStream alloc] initWithURL:url headers:nil];
    AM_EXPECT([stream open:NULL]);
    AM_EQUAL(server.lastHeaders[@"range"], @"bytes=0-");
    AM_EXPECT(stream.seekable);
    AM_EQUAL_INT(stream.length, 5000);
    [stream close];
    [server stop];
}

AM_TEST(test_https_fetch_tries_again_after_a_dropped_connection) {
    AMTestServer *server = [AMTestServer new];
    AM_EXPECT([server start]);
    NSData *body = [@"{\"id\":\"x\"}" dataUsingEncoding:NSUTF8StringEncoding];
    NSURL *url = [server serve:body at:@"/manifest.json" type:@"application/json"];
    server.dropsRequests = 1;
    NSError *error = nil;
    AM_EQUAL([AMHTTPStream fetch:url headers:nil finalURL:NULL error:&error], body);
    AM_EQUAL_INT(server.requestCount, 2);
    // Two drops in a row fail: the fetch tries one more time only.
    server.dropsRequests = 2;
    AM_EXPECT([AMHTTPStream fetch:url headers:nil finalURL:NULL error:&error] == nil);
    AM_EXPECT(error != nil);
    AM_EQUAL_INT(server.requestCount, 4);
    [server stop];
}

AM_TEST(test_https_fetch_does_not_try_again_after_an_http_error) {
    AMTestServer *server = [AMTestServer new];
    AM_EXPECT([server start]);
    NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"http://127.0.0.1:%u/none.json", server.port]];
    NSError *error = nil;
    AM_EXPECT([AMHTTPStream fetch:url headers:nil finalURL:NULL error:&error] == nil);
    AM_EQUAL_INT(error.code, AMErrorHTTPStatus);
    AM_EQUAL_INT(server.requestCount, 1);
    [server stop];
}

AM_TEST(test_https_fetch_uses_one_connection_for_many_requests) {
    AMTestServer *server = [AMTestServer new];
    server.keepsAlive = YES;
    AM_EXPECT([server start]);
    NSData *body = AMTestPattern(5000);
    NSURL *url = [server serve:body at:@"/a.json" type:@"application/json"];
    for (int i = 0; i < 3; i++) AM_EQUAL([AMHTTPStream fetch:url headers:nil finalURL:NULL error:NULL], body);
    AM_EQUAL_INT(server.requestCount, 3);
    AM_EQUAL_INT(server.connectionCount, 1);
    // A chunked answer also keeps the connection.
    server.chunked = YES;
    AM_EQUAL([AMHTTPStream fetch:url headers:nil finalURL:NULL error:NULL], body);
    AM_EQUAL_INT(server.connectionCount, 1);
    [server stop];
}

AM_TEST(test_https_fetch_connects_again_when_the_server_closed_the_idle_connection) {
    AMTestServer *server = [AMTestServer new];
    server.keepsAlive = YES;
    AM_EXPECT([server start]);
    NSData *body = AMTestPattern(100);
    NSURL *url = [server serve:body at:@"/a.json" type:@"application/json"];
    AM_EQUAL([AMHTTPStream fetch:url headers:nil finalURL:NULL error:NULL], body);
    [server closeIdleConnections];
    [NSThread sleepForTimeInterval:0.1];
    AM_EQUAL([AMHTTPStream fetch:url headers:nil finalURL:NULL error:NULL], body);
    AM_EQUAL_INT(server.connectionCount, 2);
    // A server that closes after each answer gets a new connection each time.
    // The first of these fetches still uses the open connection.
    server.keepsAlive = NO;
    for (int i = 0; i < 3; i++) AM_EQUAL([AMHTTPStream fetch:url headers:nil finalURL:NULL error:NULL], body);
    AM_EQUAL_INT(server.connectionCount, 4);
    [server stop];
}

AM_TEST(test_https_fetch_asks_for_gzip_and_inflates_it) {
    AMTestServer *server = [AMTestServer new];
    server.gzips = YES;
    AM_EXPECT([server start]);
    NSMutableString *text = [NSMutableString string];
    for (int i = 0; i < 2000; i++) [text appendFormat:@"{\"id\":\"tt%07d\",\"name\":\"Title %d\"},", i, i];
    NSData *body = [text dataUsingEncoding:NSUTF8StringEncoding];
    NSURL *url = [server serve:body at:@"/catalog.json" type:@"application/json"];
    AM_EQUAL([AMHTTPStream fetch:url headers:nil finalURL:NULL error:NULL], body);
    AM_EQUAL(server.lastHeaders[@"accept-encoding"], @"gzip");
    server.chunked = YES;
    AM_EQUAL([AMHTTPStream fetch:url headers:nil finalURL:NULL error:NULL], body);
    [server stop];
}

AM_TEST(test_https_fetch_skips_a_host_that_failed_two_times) {
    AMTestServer *server = [AMTestServer new];
    AM_EXPECT([server start]);
    NSData *body = AMTestPattern(100);
    NSURL *url = [server serve:body at:@"/a.json" type:@"application/json"];
    // Each failed fetch makes two requests: the first try and the retry.
    server.dropsRequests = 4;
    AM_EXPECT([AMHTTPStream fetch:url headers:nil finalURL:NULL error:NULL] == nil);
    AM_EXPECT([AMHTTPStream fetch:url headers:nil finalURL:NULL error:NULL] == nil);
    AM_EQUAL_INT(server.requestCount, 4);
    // The server works again, but the host is skipped for now.
    NSError *error = nil;
    AM_EXPECT([AMHTTPStream fetch:url headers:nil finalURL:NULL error:&error] == nil);
    AM_EXPECT(error != nil);
    AM_EQUAL_INT(server.requestCount, 4);
    [AMHTTPStream forgetFailedHosts];
    AM_EQUAL([AMHTTPStream fetch:url headers:nil finalURL:NULL error:NULL], body);
    [server stop];
}

AM_TEST(test_https_fetch_keeps_secrets_away_from_another_host) {
    AMTestServer *first = [AMTestServer new], *second = [AMTestServer new];
    AM_EXPECT([first start] && [second start]);
    NSURL *target = [second serve:AMTestPattern(10) at:@"/b" type:nil];
    [first serve:AMTestPattern(10) at:@"/c" type:nil];
    NSURL *away = [first redirect:@"/away" to:target.absoluteString];
    NSURL *near = [first redirect:@"/near" to:@"/c"];
    NSDictionary *headers = @{ @"authorization": @"Bearer x", @"Cookie": @"a=b", @"Referer": @"r" };
    AM_EXPECT([AMHTTPStream fetch:away headers:headers finalURL:NULL error:NULL] != nil);
    AM_EQUAL(second.lastHeaders[@"authorization"], nil);
    AM_EQUAL(second.lastHeaders[@"cookie"], nil);
    AM_EQUAL(second.lastHeaders[@"referer"], @"r");
    AMHTTPStream *stream = [[AMHTTPStream alloc] initWithURL:away headers:headers];
    AM_EXPECT([stream open:NULL]);
    AM_EQUAL(second.lastHeaders[@"authorization"], nil);
    [stream close];
    AM_EXPECT([AMHTTPStream fetch:near headers:headers finalURL:NULL error:NULL] != nil);
    AM_EQUAL(first.lastHeaders[@"authorization"], @"Bearer x");
    [first stop];
    [second stop];
}
