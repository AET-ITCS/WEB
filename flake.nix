{
  description = "Nix-managed toolchain for ITCS-Web";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";
    rust-overlay.url = "github:oxalica/rust-overlay";
    rust-overlay.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      rust-overlay,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        overlays = [ (import rust-overlay) ];
        pkgs = import nixpkgs {
          inherit system overlays;
        };

        rustTarget = "riscv64gc-unknown-linux-musl";
        rustTargetEnv = "RISCV64GC_UNKNOWN_LINUX_MUSL";
        crossPkgs = pkgs.pkgsCross.riscv64-musl;
        crossCc = crossPkgs.stdenv.cc;

        rustToolchain = pkgs.rust-bin.stable.latest.default.override {
          extensions = [
            "clippy"
            "rust-src"
            "rustfmt"
          ];
          targets = [ rustTarget ];
        };

        baseTools = with pkgs; [
          bash
          brotli
          coreutils
          findutils
          gzip
          gnutar
          gnugrep
          gnused
          nixfmt
          nodejs_22
          pkg-config
          pnpm
          rust-analyzer
          shellcheck
          shfmt
          sqlite
        ];

        toolchainTools = baseTools ++ [
          rustToolchain
          crossCc
        ];

        mkScriptApp =
          name: script: description:
          let
            app = pkgs.writeShellApplication {
              inherit name;
              runtimeInputs = toolchainTools;
              text = ''
                exec bash "${self}/scripts/${script}" "$@"
              '';
            };
          in
          {
            type = "app";
            program = "${app}/bin/${name}";
            meta.description = description;
          };
      in
      {
        apps = {
          build-backend-riscv64 =
            mkScriptApp "build-backend-riscv64" "build-backend-riscv64.sh"
              "Build the Rust backend for riscv64gc-unknown-linux-musl.";
          build-frontend =
            mkScriptApp "build-frontend" "build-frontend.sh"
              "Install pnpm dependencies and build the Vue/Vite frontend.";
          package-duo256m =
            mkScriptApp "package-duo256m" "package-duo256m.sh"
              "Assemble the Duo256M release archive.";
        };

        checks = {
          shell-scripts = pkgs.runCommand "itcs-web-shell-scripts" { nativeBuildInputs = baseTools; } ''
            shellcheck ${self}/scripts/build-backend-riscv64.sh
            shellcheck ${self}/scripts/build-frontend.sh
            shellcheck ${self}/scripts/package-duo256m.sh
            shfmt -i 2 -d ${self}/scripts/build-backend-riscv64.sh ${self}/scripts/build-frontend.sh ${self}/scripts/package-duo256m.sh
            touch "$out"
          '';

          toolchain-smoke =
            pkgs.runCommand "itcs-web-toolchain-smoke" { nativeBuildInputs = toolchainTools; }
              ''
                rustc --version
                cargo --version
                rustc --print target-list | grep -q '^${rustTarget}$'
                rust-analyzer --version
                node --version
                pnpm --version
                sqlite3 --version
                pkg-config --version
                brotli --version
                gzip --version
                tar --version
                riscv64-unknown-linux-musl-gcc --version
                touch "$out"
              '';
        };

        devShells.default = pkgs.mkShell {
          packages = toolchainTools;

          CARGO_BUILD_TARGET = rustTarget;
          "CARGO_TARGET_${rustTargetEnv}_LINKER" = "riscv64-unknown-linux-musl-gcc";
          CC_riscv64gc_unknown_linux_musl = "riscv64-unknown-linux-musl-gcc";
          AR_riscv64gc_unknown_linux_musl = "riscv64-unknown-linux-musl-ar";
          PKG_CONFIG_ALLOW_CROSS = "1";
          RUST_SRC_PATH = "${rustToolchain}/lib/rustlib/src/rust/library";

          shellHook = ''
            echo "ITCS-Web Nix shell"
            echo "  Rust target: ${rustTarget}"
            echo "  Backend:     nix run .#build-backend-riscv64"
            echo "  Frontend:    nix run .#build-frontend"
            echo "  Package:     nix run .#package-duo256m"
          '';
        };

        formatter = pkgs.nixfmt;
      }
    );
}
