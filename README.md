<div align="center">

![Armature](assets/banner.svg)

### A developer kit for iOS 6 apps on armv7

_One config file, one command, modern HTTPS_

![iOS 6](https://img.shields.io/badge/ios_6-ffc266?style=for-the-badge&logo=apple&logoColor=030712)
![armv7](https://img.shields.io/badge/armv7-fda651?style=for-the-badge&logoColor=030712)
![Objective-C](https://img.shields.io/badge/objective--c-fb8b3c?style=for-the-badge&logoColor=030712)
![Shell](https://img.shields.io/badge/posix_shell-f27946?style=for-the-badge&logo=gnubash&logoColor=030712)
![mbedTLS](https://img.shields.io/badge/mbedtls_3.6-e8664f?style=for-the-badge&logoColor=030712)
![FFmpeg](https://img.shields.io/badge/ffmpeg_7.1-c87985?style=for-the-badge&logo=ffmpeg&logoColor=030712)
![Cydia](https://img.shields.io/badge/cydia-a78bba?style=for-the-badge&logoColor=030712)
[![GPL-3.0 licence](https://img.shields.io/badge/gpl--3.0_licence-939fc6?style=for-the-badge&logoColor=030712)](LICENSE)
[![Ko-fi](https://img.shields.io/badge/ko--fi-support_this_project-7fa3d1?style=for-the-badge&logo=ko-fi&logoColor=030712)](https://ko-fi.com/stivengjekaj)

<p align="center">
  <a href="#overview"><b>Overview</b></a> |
  <a href="#modules"><b>Modules</b></a> |
  <a href="#set-up"><b>Set up</b></a> |
  <a href="#make-an-app"><b>Make an app</b></a> |
  <a href="docs/architecture.md"><b>Architecture</b></a> |
  <a href="CONTRIBUTING.md"><b>Contributing</b></a> |
  <a href="TODO.md"><b>Roadmap</b></a>
</p>

</div>

---

> [!NOTE]
> **This is version 1.0.0.** The tests pass on the Mac. Nobody ran the kit on a
> phone yet. [TODO.md](TODO.md) lists the open work.
> [CHANGELOG.md](CHANGELOG.md) lists the changes of each version.
> [docs/decisions.md](docs/decisions.md) holds each decision and its reason.

---

## Overview

**Armature** makes apps for a jailbroken iPhone with iOS 6. It builds with the
current Xcode on a Mac, and it makes a package for Cydia. An armature is the
frame inside a sculpture. This kit is the frame inside an app.

It comes from four apps for the iPhone 4S:
[RetroTube](https://github.com/Stiven-Gjekaj/RetroTube),
[Groovelet](https://github.com/Stiven-Gjekaj/Groovelet),
[ZettaLite](https://github.com/Stiven-Gjekaj/ZettaLite), and
[RecTunnelX](https://github.com/Stiven-Gjekaj/RecTunnelX). Each one had its own
copy of the same scripts. The kit has one set, and one file with the options.

The TLS of iOS 6 cannot speak to most servers of today. The kit brings mbedTLS
with TLS 1.2 and the root certificates of Mozilla.
[docs/architecture.md](docs/architecture.md) tells how the parts operate.

## Features

- One command makes an app that builds, installs, and has a test
- One file, `app.conf`, has the name and the options of the app
- Tools that compile, sign, package, install, and test
- An app gets only the modules that it chooses
- A test runner that operates on the Mac and on iOS 6
- A daemon in the same package, for an app that needs one
- A lock, so that many projects share one phone
- The kit is a copy in the app, so the app builds without this repository
- `armature update` renews the copy, and it stops when you changed a file

## Modules

| Module | What it does |
| ------ | ------------ |
| [`https`](modules/https/README.md) | TLS 1.2 with mbedTLS and the root certificates of Mozilla. The checks of the certificates are always on. |
| [`hls`](modules/hls/README.md) | A server on `127.0.0.1` for the HLS player of iOS 6. |
| [`ffmpeg`](modules/ffmpeg/README.md) | FFmpeg as one dylib, for audio only or with all the LGPL decoders. |

Each module works alone. An app that needs only HTTPS does not get FFmpeg.

## Set up

You need a Mac with Xcode, and `dpkg` from Homebrew. To draw the icons again,
you also need `librsvg`.

The kit needs `iPhoneOS9.3.sdk`. It belongs to Apple, so it is not in this
repository. The Theos project has a copy in the releases of
[theos/sdks](https://github.com/theos/sdks/releases). Put it in `sdks/`, then
run `fix-sdk.sh` one time:

```sh
brew install dpkg librsvg
mkdir -p sdks
curl -L https://github.com/theos/sdks/releases/download/master-146e41f/iPhoneOS9.3.sdk.tar.xz | tar -xJ -C sdks
tools/fix-sdk.sh
```

`fix-sdk.sh` changes the stubs of the SDK for the new Apple linker and for
iOS 6. `IOS_SDK` can name an SDK in another place.

The phone needs a jailbreak, OpenSSH, and `ldid` for the tests on the phone.
The tools use `ssh iphone4s`. Set up that host in `~/.ssh/config` with a key
for `root`, for example with a USB tunnel of `iproxy` on port 2222. `PHONE` in
`app.conf` names another host.

## Make an app

```sh
./armature new MyApp ../my-app --id io.example.myapp --module https
cd ../my-app
kit/tools/test.sh      # run the tests on the Mac
kit/tools/install.sh   # build the package, install it, and open the app
```

The new app has the tools and its modules in `kit/`. It links the SDK of the
kit when the kit has one.

| Command | Result |
| ------- | ------ |
| `./armature new NAME DIR` | A new app in `DIR` |
| `./armature modules` | The list of the modules |
| `./armature add DIR MODULE` | One more module in an app |
| `./armature update DIR` | The new version of the kit in an app |
| `kit/tools/app.sh` | `build/NAME.app` |
| `kit/tools/deb.sh` | The Cydia package in `build/` |
| `kit/tools/install.sh` | Builds the package, installs it on the phone, and opens the app |
| `kit/tools/test.sh` | The tests, on the Mac |
| `kit/tools/test.sh --phone` | The tests, on the phone |

[docs/app-conf.md](docs/app-conf.md) lists all the options of `app.conf`.
[docs/tools.md](docs/tools.md) tells what each tool does.

## Test the kit

| Command | Result |
| ------- | ------ |
| `tests/run.sh` | All the tests without FFmpeg. The first run takes some minutes. |
| `tests/run.sh --all` | Also builds and tests FFmpeg |
| `AM_LIVE=1 tests/run.sh` | Also the tests that use the internet |
| `tools/module-test.sh MODULE --phone` | The tests of one module, on the phone |

The tests of `tests/run.sh` operate on the Mac. They do not use the phone.

## Documents

| Document | What is in it |
| -------- | ------------- |
| [docs/architecture.md](docs/architecture.md) | How the parts operate |
| [docs/decisions.md](docs/decisions.md) | Each decision and its reason |
| [docs/app-conf.md](docs/app-conf.md) | The options of an app |
| [docs/tools.md](docs/tools.md) | The tools, the tests, and the phone |
| [CONTRIBUTING.md](CONTRIBUTING.md) | How to add a module, with a full example |
| [SECURITY.md](SECURITY.md) | How to report a security problem |
| [CHANGELOG.md](CHANGELOG.md) | The changes of each version |
| [TODO.md](TODO.md) | The open work and the known limits |

## Support

If you find Armature useful, you can support its development here.

[![ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/stivengjekaj)

## Licence

GPL-3.0-or-later. See [LICENSE](LICENSE). An app that you give to other persons
with code of the kit must have a licence that agrees with it.
[THIRD-PARTY.md](THIRD-PARTY.md) lists the licence of each library.
