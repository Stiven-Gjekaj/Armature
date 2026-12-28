# The tools

In an app, the tools are in `kit/tools/`. Each tool reads `app.conf`, so it
needs no name and no path. [app-conf.md](app-conf.md) lists the options.

## Build

| Tool | What it does |
| --- | --- |
| `app.sh [--debug]` | Builds `build/NAME.app`, and the daemon when there is one. |
| `deb.sh [--debug]` | Builds the app, then the Cydia package in `build/`. |
| `icons.sh` | Draws the PNG files in `resources/` from the SVG files. |
| `fix-sdk.sh` | Prepares the SDK. Run it one time. |

`--debug` adds `DEBUG_FLAGS` of `app.conf` to the options of the compiler.

The PNG files are in git, so a build does not need `rsvg-convert`. Run
`icons.sh` after you change an SVG file.

`build.sh` builds one armv7 program. `app.sh` calls it. You can also call it
for a small tool that runs on the phone:

```sh
kit/tools/build.sh build/probe probe/probe.m -framework Foundation
scp build/probe iphone4s:/tmp/
ssh iphone4s 'ldid -S /tmp/probe && /tmp/probe'
```

## Test

| Command | What it does |
| --- | --- |
| `test.sh` | Runs the tests in `TEST_DIRS` on the Mac. |
| `test.sh --phone` | Runs them on the phone, with the tests in `PHONE_TEST_DIRS`. |
| `test.sh NAME` | Runs only the tests with `NAME` in their name. |
| `AM_LIVE=1 test.sh` | Also runs the tests that use the network. |
| `module-test.sh MODULE` | Runs the tests of one module, with no other module. |

A filter that finds no test is an error.

A test is a function. The runner finds it at load time:

```objc
#import "AMTest.h"

AM_TEST(test_add_gives_the_sum) {
    AM_EQUAL_INT(1 + 2, 3);
}
```

| Macro | It fails when |
| --- | --- |
| `AM_EXPECT(condition)` | The condition is false. |
| `AM_EQUAL(actual, expected)` | The two objects are not equal. |
| `AM_EQUAL_INT(actual, expected)` | The two whole numbers are not equal. |

`AM_LIVE_ONLY()` at the start of a test skips it without `AM_LIVE=1`.
`AMTestWait(&done, seconds)` runs the run loop until `done` is `YES`.
`AMTestTemporaryDirectory()` makes an empty directory.

## The phone

`install.sh [--debug]` builds the package, installs it, and opens the app.

`phone.sh` lets many projects share one phone. A session holds the phone with
a line in `/tmp/phone.lock` on the phone. The other tools use it, so you need
it only for your own commands:

| Command | What it does |
| --- | --- |
| `phone.sh check` | Tells who has the phone. |
| `phone.sh take` | Holds the phone, or fails when it is busy. |
| `phone.sh wait [SECONDS]` | Tries again until it holds the phone. |
| `phone.sh give` | Gives the phone back. |
| `phone.sh run COMMAND...` | Waits, runs the command, and gives the phone back. |

A lock that is more than 10 minutes old does not count.

## Downloads

`fetch.sh URL SHA256 FILE` downloads a file and checks its SHA-256. The build
scripts of the modules use it. It checks the SHA-256 again each time, also for
a file that is already there.
