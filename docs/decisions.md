# Decisions

Each entry gives a choice and its reason.

## The kit

- **The kit goes into the app as a copy.** An app builds after a clone, and an
  old release of an app builds with its old kit. A git submodule brings all the
  modules into each app. A module that an app does not use must not be there.
- **One config file.** The four apps had their own copies of the scripts, and
  the copies differed only in names, directories, frameworks, and libraries.
  `app.conf` has these differences.
- **`app.conf` is a shell file.** The tools are shell scripts, so they need no
  parser. An app already runs its own scripts, so this adds no new risk.
- **Modules do not use each other.** `https` has its own log hook and does not
  need a log module. Reason: each module works alone.
- **The prefix of the kit is `AM`.** The apps have their own prefixes, so an
  app can have the code of the kit next to its own code.

## The build

These come from the four apps. Each one had a fault as its reason.

- **ARM mode, not Thumb.** The new Apple linker makes Thumb code that crashes
  on iOS 6 before `main` starts.
- **Compile with ARC, link without it.** A link with `-fobjc-arc` asks for
  `libarclite`, and new versions of Xcode do not have it.
- **The signature has SHA-1 first.** iOS 6 reads only the first code directory.
- **The package uses gzip.** The dpkg of Cydia on iOS 6 does not read xz or
  zstd.
- **An unguarded new API is an error.** The 9.3 SDK has many functions that
  iOS 6 does not have.
- **A link error stops the build.** The scripts of the apps hid one known
  warning with `grep` and lost the status of the linker. The kit hides the
  warning and keeps the status.
- **`install.sh` installs the package.** Three apps copied the bundle with
  `tar`. A package uses the same path as Cydia, so each installation also
  tests the package, and Cydia can remove the app.

## https

- **mbedTLS, not the TLS of iOS 6.** See `modules/https/README.md`.
- **The checks of the certificates have no off switch.** The user can trust one
  host. The app cannot trust all hosts.
- **mbedTLS has its thread locks on.** Many connections share one random
  generator. With no locks, two threads can free the same memory and stop
  the app. A test in ZettaLite showed this.
- **`Authorization` and `Cookie` stay with their host.** In ZettaLite, all
  headers go with a redirect. A kit does not know what the headers hold.
- **TLS 1.2 is the newest version.** ZettaLite made this choice, and the servers
  accept it. TLS 1.3 needs more work on iOS 6.

## ffmpeg

- **Two profiles.** Groovelet needs five audio formats, and ZettaLite needs all
  formats. The size of the dylib is very different.
- **One dylib, not static libraries.** The LGPL lets a user replace the
  library. A dylib makes this possible.
- **No GPL part of FFmpeg.** An app can then choose its license for its own
  FFmpeg code.
- **The build operates in `/tmp`.** The build of FFmpeg does not accept a space
  in a path.
- **There is no change for DASH.** ZettaLite changes the DASH demuxer of 7.1.1.
  Version 7.1.6 already uses the `io_open` hook.

## hls

- **One method for all files.** The server of RetroTube gives each path to the
  source. The server of ZettaLite knows only a playlist and numbers. The first
  one can do the work of the second one.

## The SDK

- **The SDK is not in git.** It belongs to Apple. The README tells where to get
  it, and CI downloads it for each run and checks its SHA-256.
