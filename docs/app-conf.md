# app.conf

`app.conf` is in the root of an app. Each tool reads it. It is a shell file:
`NAME=value`, with quotes when the value has a space. A list has a space
between its entries. A path is relative to the app and has no space.

`tools/config.sh` has the defaults.

## The app

| Option | Default | What it does |
| --- | --- | --- |
| `APP_NAME` | necessary | The name of the program and of the bundle. Letters, digits, `-`, `_`. |
| `BUNDLE_ID` | necessary | The bundle ID and the name of the package. Lower case. |
| `VERSION` | necessary | The version of the app and of the package. |
| `DESCRIPTION` | `APP_NAME` | The text in Cydia. |
| `AUTHOR` | none | The author in Cydia. |
| `HOMEPAGE` | none | The URL in Cydia. |
| `SECTION` | `Utilities` | The section in Cydia. |
| `DEPENDS` | `firmware (>= 6.0)` | The packages that the app needs. |

The tools write the name, the ID, and the version into the `Info.plist` of the
bundle. The name under the icon is `CFBundleDisplayName` in
`resources/Info.plist`.

## The code

| Option | Default | What it does |
| --- | --- | --- |
| `MODULES` | none | The modules of the kit. |
| `CORE_DIRS` | `src/core` | Code that operates on the Mac and on the phone. |
| `PHONE_DIRS` | none | Code that operates only on the phone, for example with FFmpeg. |
| `UI_DIRS` | `src/ui` | The views and `main.m`. The tests do not have them. |
| `TEST_DIRS` | `tests` | Tests for the Mac and the phone. |
| `PHONE_TEST_DIRS` | none | Tests for the phone only. |
| `CORE_FRAMEWORKS` | none | Frameworks for the code in `CORE_DIRS`. |
| `PHONE_FRAMEWORKS` | none | More frameworks for `PHONE_DIRS`. |
| `UI_FRAMEWORKS` | `UIKit CoreGraphics` | More frameworks for the app. |
| `LIBS` | none | Options for the linker, for example `-lsqlite3`. |
| `CFLAGS` | none | Options for the compiler: only `-I` and `-D`. |
| `DEBUG_FLAGS` | none | More `-D` options for `--debug`. |
| `FFMPEG_PROFILE` | `audio` | See `modules/ffmpeg/README.md`. |

A tool compiles each `.m` and `.c` file in a directory. It does not look in
the directories below it. Foundation is always there.

## The images

| Option | Default | What it does |
| --- | --- | --- |
| `ICON` | `assets/brand/icon-ios6.svg` | The icon. |
| `LAUNCH` | `assets/launch.svg` | The launch image. |
| `TAB_ICONS` | none | Names. `Home` draws `assets/tabs/Home.svg` as `Tab-Home.png`. |
| `IMAGES` | none | More images as `FILE.svg:NAME:SIZE`, for example `assets/cover.svg:Cover:280`. |

## The phone

| Option | Default | What it does |
| --- | --- | --- |
| `PHONE` | `iphone4s` | The ssh host of the phone. |
| `FIXTURES` | none | A script that writes test files into `build/fixtures/`. The tests on the phone find them in `fixtures/`. |

## The daemon

| Option | Default | What it does |
| --- | --- | --- |
| `DAEMON` | none | The name of a program in `/usr/libexec`. |
| `DAEMON_PLIST` | none | The launchd file. Its name is the label of the job. |
| `DAEMON_DIRS` | none | The `main.m` of the daemon. The tests do not have it. |
| `DAEMON_CORE_DIRS` | none | More code of the daemon that also operates on the Mac. |
| `DAEMON_PHONE_DIRS` | none | More code of the daemon for the phone only. |
| `DAEMON_FRAMEWORKS` | none | Frameworks for the daemon. |
| `DAEMON_MODULES` | none | Modules for the daemon. A module with a dylib is not possible. |

The daemon also gets the code in `CORE_DIRS`.

## Other files

- `resources/`: each file goes into the bundle.
- `licenses/`: each file goes into the bundle.
- `packaging/`: `preinst`, `postinst`, `prerm`, and `postrm` replace the
  scripts of the kit with the same name.
