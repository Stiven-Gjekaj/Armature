# Armature

A developer kit for iOS 6 apps on armv7. It builds with the current Xcode on a
Mac and makes packages for a jailbroken iPhone.

It comes from four apps: RetroTube, Groovelet, ZettaLite, and RecTunnelX.

- **Build tools**: compile, sign, package, install, and test. One file,
  `app.conf`, has the name and the options.
- **A template**: one command makes an app that builds, installs, and has a
  test.
- **Modules**: an app gets only the modules that it chooses.

| Module | What it does |
| --- | --- |
| [`https`](modules/https/README.md) | TLS 1.2 with mbedTLS and the root certificates of Mozilla. The checks of the certificates are always on. |
| [`hls`](modules/hls/README.md) | A server on 127.0.0.1 for the HLS player of iOS 6. |
| [`ffmpeg`](modules/ffmpeg/README.md) | FFmpeg as one dylib, for audio only or with all the LGPL decoders. |

## What you need

- A Mac with Xcode or its command line tools.
- `brew install dpkg` for the package, and `brew install librsvg` to draw the
  icons again.
- A jailbroken device with armv7, iOS 6, and OpenSSH. The ssh host
  `iphone4s` must be in `~/.ssh/config`, with a key for `root`. `PHONE` in
  `app.conf` names another host.
- `ldid` on the phone, for the tests on the phone.

## Get the SDK

The kit needs `iPhoneOS9.3.sdk`. It belongs to Apple, so it is not in this
repository. The Theos project has a copy at
<https://github.com/theos/sdks/releases>. Put it in `sdks/`:

```sh
mkdir -p sdks
curl -L https://github.com/theos/sdks/releases/download/master-146e41f/iPhoneOS9.3.sdk.tar.xz | tar -xJ -C sdks
tools/fix-sdk.sh
```

`fix-sdk.sh` changes the stubs of the SDK, so that the new Apple linker accepts
them. Run it one time. `IOS_SDK` can name an SDK in another place.

## Make an app

```sh
./armature new MyApp ../my-app --id io.example.myapp --module https
cd ../my-app
kit/tools/test.sh      # run the tests on the Mac
kit/tools/install.sh   # build the package, install it, and open the app
```

The new app has the tools and its modules in `kit/`. It links the SDK of the
kit when the kit has one.

```sh
./armature modules                 # list the modules
./armature add ../my-app hls       # add a module to an app
./armature update ../my-app        # update the kit in an app
```

[docs/app-conf.md](docs/app-conf.md) lists all the options of `app.conf`.

## Test the kit

```sh
tests/run.sh             # some minutes the first time
tests/run.sh --all       # also builds FFmpeg
AM_LIVE=1 tests/run.sh   # also uses the network
```

The tests operate on the Mac. They do not use the phone. For the phone, run
`tools/module-test.sh MODULE --phone`.

## More

- [CONTRIBUTING.md](CONTRIBUTING.md): how to add a module, with an example.
- [docs/architecture.md](docs/architecture.md): how the parts operate.
- [docs/decisions.md](docs/decisions.md): each decision and its reason.
- [CHANGELOG.md](CHANGELOG.md): the changes of each version.

## License

GPL-3.0-or-later. An app that you give to other persons with code of the kit
must have a license that agrees with it. [THIRD-PARTY.md](THIRD-PARTY.md) lists
the license of each library.
