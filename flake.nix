{
  description = "cnsb: the guided image-builder TUI for nixnas (configure, build and flash the USB image). Deployed and released through nixnas.";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      lib = nixpkgs.lib;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAll = f: lib.genAttrs systems (s: f s nixpkgs.legacyPackages.${s});

      # Only the crate: docs and CI edits do not rebuild the package.
      src = lib.fileset.toSource {
        root = ./.;
        fileset = lib.fileset.unions [
          ./Cargo.toml
          ./Cargo.lock
          ./src
          ./LICENSE
        ];
      };
      version = (lib.importTOML ./Cargo.toml).package.version;
    in
    {
      packages = forAll (
        system: pkgs: rec {
          # The guided TUI: `nix run github:...#tui`. `cargo test` runs as the package's check phase.
          tui = pkgs.rustPlatform.buildRustPackage {
            pname = "nixnas-tui";
            inherit version src;
            cargoLock.lockFile = ./Cargo.lock;
            nativeBuildInputs = [ pkgs.makeWrapper ];
            # The TUI shells out. `nix`/`sops`/`ssh` intentionally come from the operator's
            # OWN PATH (their flake, their keys), so we PREFIX (not replace) with only the
            # small, always-required device tools it can't assume are installed: gptfdisk
            # (sgdisk, the grow-to-fill partition extend), util-linux (blockdev/lsblk, the
            # exact byte-size read and device listing), cryptsetup + f2fs-tools (the
            # workbench grow: open the LUKS store, offline resize.f2fs, close), and
            # mkpasswd (the console-auth yescrypt hash the build injects). Without this,
            # the workbench grow degrades to a non-fatal warning and the build's auth-hash
            # step fails with an actionable message on hosts lacking the tools.
            postInstall = ''
              wrapProgram $out/bin/nixnas \
                --prefix PATH : ${
                  lib.makeBinPath [
                    pkgs.gptfdisk
                    pkgs.util-linux
                    pkgs.cryptsetup
                    pkgs.f2fs-tools
                    pkgs.mkpasswd
                  ]
                }
            '';
            meta = {
              description = "nixnas: guided TUI to configure, build, and flash a nixnas USB stick.";
              license = lib.licenses.asl20;
              mainProgram = "nixnas";
            };
          };
          default = tui;

          # The release binary: static musl, no wrapper (the operator's own PATH supplies the
          # tools it shells out to).
          tui-musl = pkgs.pkgsStatic.rustPlatform.buildRustPackage {
            pname = "nixnas-tui";
            inherit version src;
            cargoLock.lockFile = ./Cargo.lock;
            meta = {
              description = "nixnas-tui as a static musl binary.";
              license = lib.licenses.asl20;
              mainProgram = "nixnas";
            };
          };
        }
      );

      checks = forAll (
        system: pkgs: {
          # Builds the crate and runs its unit tests.
          tui-build = self.packages.${system}.tui;
          # Lints with warnings denied.
          tui-clippy = self.packages.${system}.tui.overrideAttrs (old: {
            pname = "nixnas-tui-clippy";
            nativeBuildInputs = old.nativeBuildInputs ++ [ pkgs.clippy ];
            buildPhase = "cargo clippy --frozen --locked -- -D warnings";
            doCheck = false;
            installPhase = "touch $out";
            postInstall = "";
          });
        }
      );

      formatter = forAll (_: pkgs: pkgs.nixfmt-rfc-style);
    };
}
