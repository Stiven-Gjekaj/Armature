# Roadmap

The reason for each choice is in [docs/decisions.md](docs/decisions.md).

## Before the first release

- Install a new app on the iPhone 4S and open it.
- Run the tests of each module on the phone:
  `tools/module-test.sh MODULE --phone`.
- Run the daemon of a new app on the phone.

## Later

- Move RetroTube, Groovelet, ZettaLite, and RecTunnelX to the kit, one app at
  a time.

## Known limits

- The tests ran on the Mac only. The tests of `install.sh` use a false `ssh`
  and a false `scp`.
- The kit makes armv7 code only.
- The module `https` speaks TLS 1.2, not TLS 1.3.
