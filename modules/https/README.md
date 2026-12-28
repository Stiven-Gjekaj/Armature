# https

HTTPS for iOS 6 with TLS 1.2 from mbedTLS.

The TLS of iOS 6 has no AES-GCM and no ChaCha20, and many servers accept only
these ciphers now. iOS 6 also does not know the newer root certificates. This
module brings its own TLS and the root certificates of Mozilla.

## Use

Fetch a small file. It blocks, so do not call it on the main thread.

    #import "AMHTTPStream.h"

    NSError *error = nil;
    NSData *data = [AMHTTPStream fetch:[NSURL URLWithString:@"https://example.org/list.json"]
                               headers:nil finalURL:NULL error:&error];

Read a large file as a stream, with seek:

    AMHTTPStream *stream = [[AMHTTPStream alloc] initWithURL:url headers:@{ @"Referer": @"https://example.org/" }];
    if ([stream open:&error]) {
        uint8_t bytes[32768];
        NSInteger count = [stream read:bytes length:sizeof(bytes) error:&error];
        [stream seekTo:1000000 error:&error];
        [stream close];
    }

`AMConnection` gives one TCP or TLS connection for another protocol.
`AMSetHTTPSLogHandler` sends the log lines of the module to the app.

## Certificate checks

The checks are always on. There is no option that turns them off. A
connection fails before the app sends its request when the certificate:

- has no known authority,
- is for another host,
- is too old or too new.

The error is `AMErrorUntrustedHost`, and `userInfo[AMUntrustedHostKey]` has
the host. The app can show the error and ask the user. When the user agrees,
call `[[AMTrust shared] trustHost:host]`. This accepts that one host only.

## Limits

- The list of `AMTrust` holds the host, not the certificate. The app also
  accepts a later bad certificate of a host in the list.
- A redirect from https to http is followed. Look at `finalURL` when this is
  important. `Authorization` and `Cookie` do not go with such a redirect, and
  they do not go to another host. The other headers do.
- The module sends only GET requests.
- The module does not look for revoked certificates.
- The module does not use TLS 1.3.

## Update

- `scripts/cacert.sh` gets the newest root certificates. Do this before each
  release of an app.
- `scripts/mbedtls.sh` has the version and the SHA-256 of mbedTLS.

## Tests

    tools/module-test.sh https
    AM_LIVE=1 tools/module-test.sh https

The tests make their own authority and their own HTTPS server. With
`AM_LIVE=1`, they also connect to mozilla.org and to the bad servers of
badssl.com.

## Licenses

- mbedTLS 3.6.8: Apache-2.0 OR GPL-2.0-or-later. The kit uses it under the
  GPL.
- `resources/cacert.pem`: MPL-2.0.
