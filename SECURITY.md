<div align="center">
  <a href="README.md"><b>Armature</b></a>
</div>

# Security Policy

## Supported versions

Fixes go to the latest version on the default branch.
Older versions are not maintained.

An app has its own copy of the kit. Run `armature update` in each app to get a
fix, then make a new package.

## Reporting a vulnerability

Report security problems privately, and not through a public issue.

- Preferred: open a private security advisory with the "Report a vulnerability"
  button on the Security tab of this repository.
- Alternative: email the maintainer at stivenagostingjekaj@gmail.com.

Include the steps to reproduce, the version in `VERSION`, and the impact as you
understand it.
You can expect a first answer within a few days.

## The threat model

**The network is untrusted.** iOS 6 gets no security updates, so the kit brings
its own TLS and its own root certificates.

**These are in scope:**

- A connection of the module `https` that accepts a bad certificate without the
  consent of the user for that host.
- A server that makes the module `https` read or write memory outside its
  buffers.
- A header with a secret that goes to another host after a redirect.
- A device on the network that reaches the server of the module `hls`.
- A build that uses a download with a wrong SHA-256.

**These are out of scope:**

- Bugs of iOS 6 and of the jailbreak.
- Bugs inside mbedTLS, FFmpeg, and dav1d. Report them to these projects. A
  version in the kit that is too old is in scope.
