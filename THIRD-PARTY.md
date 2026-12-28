# Licenses

The kit is GPL-3.0-or-later. `LICENSE` has the text.

The kit uses the parts of others in this table. A module puts its license
texts into each app that uses it. An app without the module does not get the
part.

| Part | Version | Module | License | Text | In git |
| --- | --- | --- | --- | --- | --- |
| [mbedTLS](https://github.com/Mbed-TLS/mbedtls) | 3.6.8 | `https` | Apache-2.0 OR GPL-2.0-or-later | `modules/https/licenses/mbedTLS-LICENSE.txt` | no, the build gets it |
| [Root certificates of Mozilla](https://curl.se/docs/caextract.html) | 2026-12-03 | `https` | MPL-2.0 | `modules/https/licenses/cacert-MPL-2.0.txt` | yes, `cacert.pem` |
| [FFmpeg](https://ffmpeg.org) | 7.1.6 | `ffmpeg` | LGPL-2.1-or-later | `modules/ffmpeg/licenses/FFmpeg-LGPL-2.1.txt` | no, the build gets it |
| [dav1d](https://code.videolan.org/videolan/dav1d) | 1.5.1 | `ffmpeg`, profile `full` | BSD-2-Clause | `modules/ffmpeg/licenses/dav1d-LICENSE.txt` | no, the build gets it |

Each version is compatible with the GPL-3.0. The kit uses mbedTLS under
GPL-2.0-or-later, and it takes the GPL-3.0 from "or later".

The apps link zlib and libxml2 of iOS. The kit does not include them.

The iPhoneOS 9.3 SDK belongs to Apple. It is not in the kit, and the GPL of
the kit does not cover it.

Meson and Ninja (Apache-2.0) build dav1d on the Mac. No part of them goes into
an app.
