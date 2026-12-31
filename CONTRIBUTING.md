# Contributing

Read [AGENTS.md](AGENTS.md) for the rules of the text and of the commits. They
apply to a person and to an agent.

Read the [rules of the organization](https://github.com/ZeroWarnings/.github/blob/main/CONTRIBUTING.md)
first: open one pull request at a time, run your change yourself, and know each
line of it.

Before you start, get the SDK as [README.md](README.md) shows. Before you make
a pull request, run `tests/run.sh`.

## Rules for a module

- A module works alone. It does not include a file of another module.
- A module has one purpose. A user must be able to say it in one sentence.
- A module has tests that operate on the Mac. When this is not possible, it
  has `MODULE_MAC=no` and tests for the phone.
- Each class and each C function that is not `static` starts with `AM`.
- Each test name starts with `test_` and the name of the module.
- A library of others comes from its own site at build time. The script pins
  the version and the SHA-256, and it uses `tools/fetch.sh`.
- The license of a library agrees with the GPL-3.0. Its text is in `licenses/`,
  and `THIRD-PARTY.md` has a line for it.
- No file of an Apple SDK goes into git.

## Add a module: a full example

This example adds the module `gzip`. It makes gzip data with the zlib of
iOS 6. `tests/contributing.sh` makes the module from the text of this page and
runs it, so the example always operates.

### 1. Write the configuration

The first line is a comment that tells what the module does.
`armature modules` shows it. `MODULE_LINK` adds zlib to the link.
[docs/architecture.md](docs/architecture.md) lists all the variables.

`modules/gzip/module.conf`:

```sh
# Make and read gzip data with the zlib of iOS.
MODULE_LINK=-lz
```

### 2. Write the test

Write the test first. Each `AM_TEST` function registers itself, so there is no
list to change.

`modules/gzip/tests/AMGzipTests.m`:

```objc
#import "AMTest.h"
#import "AMGzip.h"

AM_TEST(test_gzip_gives_the_same_data_back) {
    NSMutableData *data = [NSMutableData dataWithLength:200000];
    memset(data.mutableBytes, 'a', data.length);
    NSData *small = AMGzip(data);
    AM_EXPECT(small.length > 0 && small.length < 1000);
    AM_EQUAL(AMGunzip(small, data.length), data);
}

AM_TEST(test_gzip_refuses_bad_data) {
    NSData *bad = [@"this is not gzip" dataUsingEncoding:NSUTF8StringEncoding];
    AM_EQUAL(AMGunzip(bad, 1000), nil);
}

AM_TEST(test_gzip_refuses_data_over_the_limit) {
    NSData *small = AMGzip([NSMutableData dataWithLength:100000]);
    AM_EQUAL(AMGunzip(small, 99999), nil);
}
```

### 3. Write the code

`modules/gzip/src/AMGzip.h`:

```objc
// Gzip data in memory.

#import <Foundation/Foundation.h>

// Returns the data as gzip, or nil on an error.
NSData *AMGzip(NSData *data);

// Returns the plain data. Returns nil when the data is not gzip, or when the
// plain data has more than limit bytes.
NSData *AMGunzip(NSData *data, NSUInteger limit);
```

`modules/gzip/src/AMGzip.m`:

```objc
#import "AMGzip.h"
#include <zlib.h>

// zlib adds the gzip head when the window has 16 more bits.
static const int AMGzipWindow = 15 + 16;

NSData *AMGzip(NSData *data) {
    z_stream zip;
    memset(&zip, 0, sizeof(zip));
    if (deflateInit2(&zip, Z_DEFAULT_COMPRESSION, Z_DEFLATED, AMGzipWindow, 8, Z_DEFAULT_STRATEGY) != Z_OK) return nil;
    NSMutableData *out = [NSMutableData dataWithLength:deflateBound(&zip, (uLong)data.length)];
    zip.next_in = (Bytef *)data.bytes;
    zip.avail_in = (uInt)data.length;
    zip.next_out = out.mutableBytes;
    zip.avail_out = (uInt)out.length;
    int status = deflate(&zip, Z_FINISH);
    out.length = zip.total_out;
    deflateEnd(&zip);
    return status == Z_STREAM_END ? out : nil;
}

NSData *AMGunzip(NSData *data, NSUInteger limit) {
    z_stream zip;
    memset(&zip, 0, sizeof(zip));
    if (inflateInit2(&zip, AMGzipWindow) != Z_OK) return nil;
    NSMutableData *out = [NSMutableData data];
    zip.next_in = (Bytef *)data.bytes;
    zip.avail_in = (uInt)data.length;
    uint8_t part[16384];
    int status = Z_OK;
    while (status == Z_OK && out.length <= limit) {
        zip.next_out = part;
        zip.avail_out = sizeof(part);
        status = inflate(&zip, Z_NO_FLUSH);
        [out appendBytes:part length:sizeof(part) - zip.avail_out];
    }
    inflateEnd(&zip);
    return status == Z_STREAM_END && out.length <= limit ? out : nil;
}
```

### 4. Write the README

Tell what the module does, how to use it, its limits, and its licenses.

`modules/gzip/README.md`:

```md
# gzip

Make and read gzip data in memory.

    #import "AMGzip.h"

    NSData *small = AMGzip(data);
    NSData *plain = AMGunzip(small, 1024 * 1024);

`AMGunzip` returns nil when the plain data is larger than the limit.

## Licenses

The module has only code of the kit: GPL-3.0-or-later. It links the zlib of
iOS.
```

### 5. Run it

Run the tests on the Mac. The module is alone in this program, so this also
shows that it does not need another module.

    tools/module-test.sh gzip

The result is:

    3 tests, 0 failed, 0 skipped

Build an app for armv7 that has the module:

    ./armature new GzipDemo /tmp/gzip-demo --module gzip
    /tmp/gzip-demo/kit/tools/deb.sh

Run all the tests of the kit. They find the new module without a change:

    tests/run.sh

### 6. Commit

Put the code and its tests in one commit, and the documentation in a different
commit:

    feat: add the gzip module
    docs: add the README of the gzip module
    docs: list the gzip module in the README

## A module with a library of others

`modules/https` is the example. It has these files more:

- `scripts/mbedtls.sh`: `MODULE_BUILD` names it. It gets `MODULE`, `OUT`, `DL`,
  `SDK`, `TOOLS`, and `TARGET` (`phone` or `mac`). It downloads the source with
  `tools/fetch.sh` and writes the headers and the library into `OUT`.
- `config/`: files that only the build of the library needs.
- `licenses/`: the license texts. They go into each app with the module.
- `resources/`: files for the app bundle. `MODULE_RESOURCES` names them.

Add a line to `THIRD-PARTY.md`. `tests/lint.sh` fails without it.

## Releases

1. Change `VERSION`.
2. Add an entry to `CHANGELOG.md`.
3. Push the tag `v` and the version. The release workflow runs all the tests,
   and it publishes the kit with the text of the entry.
