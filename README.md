# ITCS-Web

Duo256M lightweight web dashboard. The project is designed around a Rust backend,
a Vue/Vite frontend, SQLite persistence, and a Buildroot/SysV deployment target.

## Toolchain

All development tools are managed by Nix. Enter the development shell with:

```sh
nix develop
```

The shell provides Rust stable, `rustfmt`, `clippy`, `rust-analyzer`, the
`riscv64gc-unknown-linux-musl` Rust target, the matching RISC-V musl C linker,
Node.js 22, pnpm, sqlite3, and packaging/checking utilities.

## Build Commands

```sh
nix run .#build-backend-riscv64
nix run .#build-frontend
nix run .#package-duo256m
```

The repository currently contains the architecture docs and empty `backend/` and
`frontend/` directories. The build commands intentionally fail fast with clear
messages until `backend/Cargo.toml`, `backend/Cargo.lock`,
`frontend/package.json`, and `frontend/pnpm-lock.yaml` are added.

## Checks

```sh
nix flake check
```

This verifies the Nix flake, shell scripts, and toolchain availability.
