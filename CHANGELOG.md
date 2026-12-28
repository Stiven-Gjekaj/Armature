# Changelog

Each version has an entry here, newest first. A version is
`MAJOR.MINOR.PATCH`. A new major number can break an app.

## 1.0.0

The first version. The tests pass on the Mac. The kit did not run on a phone yet.

- One set of build tools for the four apps, with one file for the options.
- `armature new` makes an app with a test.
- The module `https`: mbedTLS 3.6.8 and the root certificates of Mozilla.
- The module `hls`: the local server for the HLS player.
- The module `ffmpeg`: FFmpeg 7.1.6, with the profiles `audio` and `full`.
