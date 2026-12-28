# Architecture

## The parts

    armature        makes an app, adds a module, updates the kit in an app
    tools/          the build, the package, the installation, and the tests
    testing/        the test runner: AMTest.h and main.m
    modules/NAME/   one module
    template/       the files of a new app
    tests/          the tests of the kit

## An app

`armature new` copies `template/` into a new directory. It copies `tools/`,
`testing/`, `docs/`, and only the chosen modules into `kit/` of the app. So an
app builds without this repository, and an app with only `https` has no
FFmpeg.

    my-app/
      app.conf      the name and the options
      src/ tests/ resources/ assets/
      kit/          the tools and the modules
      kit/SUMS      the SHA-256 of each file in kit/
      sdks/         the SDK, not in git
      build/        the output, not in git

`armature update` replaces the files in `kit/`. It compares them with
`kit/SUMS` first, and it stops when a file has changes.

## The tools

- `config.sh`: each tool reads it first. It finds the app and the SDK, reads
  `app.conf`, and reads the modules.
- `build.sh`: compiles and links one armv7 program.
- `app.sh`: makes the bundle and the daemon with `build.sh`.
- `deb.sh`: signs the bundle and makes the Cydia package.
- `install.sh`: installs the package on the phone and opens the app.
- `test.sh`: runs the tests of an app. `module-test.sh` runs the tests of one
  module. Both use `run-tests.sh`.
- `phone.sh`: the lock that lets many projects share one phone.
- `icons.sh`: draws the PNG files. `fix-sdk.sh`: prepares the SDK.
  `fetch.sh`: downloads a file and checks its SHA-256.

The tools find the app with `app.conf` in the directory above the kit. Without
it, they operate on the kit itself. `module-test.sh` uses this.

## A module

`module.conf` tells the tools what the module has:

| Variable | What it is |
| --- | --- |
| first line | A comment. `armature modules` shows it. |
| `MODULE_MAC` | `no` when the module does not operate on the Mac. |
| `MODULE_BUILD` | A script that builds a library of others. |
| `MODULE_OPTIONS` | The arguments of this script. |
| `MODULE_INCLUDES` | Directories with headers, in the output of the script. |
| `MODULE_LIBRARIES` | Static libraries, in the output of the script. |
| `MODULE_DYLIBS` | Dylibs for the bundle, in the output of the script. |
| `MODULE_LINK` | Options for the linker, for example `-lz`. |
| `MODULE_FRAMEWORKS` | Frameworks. |
| `MODULE_RESOURCES` | Files of the module for the bundle. |

The files in `src/` compile into the app. The files in `licenses/` go into the
bundle. `module-test.sh` runs the files in `tests/`. The tests of an app do not
have them.

`MODULE_BUILD` runs one time for the phone and one time for the Mac. The
output goes into `build/modules/NAME/TARGET/`. It runs again when
`module.conf`, `scripts/`, `config/`, or the options change.

## The path of a build

    app.conf + module.conf
      -> MODULE_BUILD of each module  (fetch.sh checks the SHA-256)
      -> build.sh                     (compile with ARC, link)
      -> app.sh                       (bundle, Info.plist, resources, licenses)
      -> deb.sh                       (sign with SHA-1 first, package)
      -> install.sh                   (lock, scp, dpkg, open)
