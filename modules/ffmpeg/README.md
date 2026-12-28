# ffmpeg

FFmpeg 7.1.6 for armv7 iOS 6, as one dylib in the app bundle.

## Profiles

Set `FFMPEG_PROFILE` in `app.conf`:

- `audio` (the default): the decoders and the demuxers of FLAC, Opus, Vorbis,
  APE, and WavPack, and the resampler. It has no network.
- `full`: all the LGPL decoders and demuxers, the scaler, the AAC encoder, the
  MPEG-TS muxer, and dav1d for AV1.

The first build of a profile takes some minutes. The result stays in
`build/modules/ffmpeg/` until the version, the scripts, or the profile change.

## Use

    #include <libavcodec/avcodec.h>
    #include <libavformat/avformat.h>

Put the code that calls FFmpeg in a directory of `PHONE_DIRS`, because the
build is only for armv7. The tests on the Mac do not have FFmpeg.

FFmpeg has no TLS here. In the `full` profile, open each URL in the app and
give the bytes to FFmpeg with the `io_open` hook of `AVFormatContext`. The
module `https` can read the URL. The two modules do not need each other.

## Changes to FFmpeg

`scripts/ffmpeg.sh` makes these changes and gives the reason for each one:

- a local label in `libavutil/arm/asm.S`, for the new Apple linker,
- r9 is saved in `libavcodec/arm/synth_filter_neon.S`, for the DTS decoder,
- `clock_gettime` is off, because iOS 6 does not have it,
- `config/builtins.c` adds a function that iOS 6 does not have.

A build stops when a change to the source does not fit a new version.

## Tests

    tests/ffmpeg.sh audio                       # in the kit
    tools/module-test.sh ffmpeg --build-phone   # build the tests for the phone
    tools/module-test.sh ffmpeg --phone         # run them on the phone

## Licenses

- FFmpeg: LGPL-2.1-or-later. The build has no GPL part and no nonfree part.
- dav1d 1.5.1, only in `full`: BSD-2-Clause.

The license texts go into the app bundle. When you give the app to other
persons, also give them the source of this FFmpeg: the version above and
the scripts of this module.
