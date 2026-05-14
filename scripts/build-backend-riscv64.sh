#!/usr/bin/env bash
set -euo pipefail

TARGET="riscv64gc-unknown-linux-musl"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
BACKEND_DIR="${REPO_ROOT}/backend"

fail() {
  printf 'error: %s\n' "$*" >&2
  exit 2
}

if [[ ! -f "${BACKEND_DIR}/Cargo.toml" ]]; then
  fail "backend/Cargo.toml is missing. Add the Rust backend crate before running the RISC-V build."
fi

if [[ ! -f "${BACKEND_DIR}/Cargo.lock" ]]; then
  fail "backend/Cargo.lock is missing. Run 'nix develop -c cargo generate-lockfile' after adding backend/Cargo.toml."
fi

export CARGO_BUILD_TARGET="${TARGET}"
export CARGO_TARGET_RISCV64GC_UNKNOWN_LINUX_MUSL_LINKER="${CARGO_TARGET_RISCV64GC_UNKNOWN_LINUX_MUSL_LINKER:-riscv64-unknown-linux-musl-gcc}"
export CC_riscv64gc_unknown_linux_musl="${CC_riscv64gc_unknown_linux_musl:-riscv64-unknown-linux-musl-gcc}"
export AR_riscv64gc_unknown_linux_musl="${AR_riscv64gc_unknown_linux_musl:-riscv64-unknown-linux-musl-ar}"
export PKG_CONFIG_ALLOW_CROSS="${PKG_CONFIG_ALLOW_CROSS:-1}"

cd "${BACKEND_DIR}"
cargo build --locked --release --target "${TARGET}" "$@"

printf 'backend binary: %s\n' "${BACKEND_DIR}/target/${TARGET}/release/itcs-web"
