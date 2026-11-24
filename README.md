# cnsb

<!-- ccid:security:begin (rendered by ccid render; do not edit by hand) -->
**Security and dependencies:** watched by Renovate (with OSV vulnerability alerts); an update is merged only when its tests pass. See the [security policy](SECURITY.md).
<!-- ccid:security:end -->

The guided image-builder TUI for [nixnas](https://forge.corbet.ch/corbet-nix/nixnas): configure a
host, build its personalised USB image locally on a trusted machine, and flash it. Rust, with
`ratatui`; the binary is called `nixnas` (crate `nixnas-tui`).

nixnas owns the NixOS modules, the image definition and the VM tests, and consumes this repo as a
flake input. The history of `tui/` was extracted from that repository.

Licence: Apache-2.0 (see `LICENSE`).

```
nix flake check                 # builds, runs the unit tests, runs clippy -D warnings
nix build .#tui                 # the wrapped TUI
nix build .#tui-musl            # the static release binary
```
