# @NAME@

An app for iOS 6 on armv7. It uses the Armature kit in `kit/`.

## Build

Put `iPhoneOS9.3.sdk` in `sdks/` one time. `kit/README.md` tells where to get
it.

    kit/tools/test.sh           # run the tests on this Mac
    kit/tools/test.sh --phone   # run the tests on the phone
    kit/tools/app.sh            # build build/@NAME@.app
    kit/tools/deb.sh            # build the Cydia package
    kit/tools/install.sh        # install the package on the phone and open it
    kit/tools/icons.sh          # draw the PNG files again from assets/

The phone is the ssh host `iphone4s`. `PHONE` in `app.conf` names another
host.

## Files

- `app.conf`: the name, the version, and the options.
- `src/core/`: the code that also operates on the Mac. It has the tests.
- `src/ui/`: the views.
- `tests/`: the tests.
- `kit/`: the tools and the modules. Do not change them here, because an
  update of the kit replaces them.

## License

The code in `kit/` is GPL-3.0-or-later. An app that you give to other persons
with this code must also use a license that agrees with the GPL-3.0.
