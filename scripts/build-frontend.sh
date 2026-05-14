#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
FRONTEND_DIR="${REPO_ROOT}/frontend"

fail() {
  printf 'error: %s\n' "$*" >&2
  exit 2
}

if [[ ! -f "${FRONTEND_DIR}/package.json" ]]; then
  fail "frontend/package.json is missing. Add the Vue/Vite frontend before running the frontend build."
fi

if [[ ! -f "${FRONTEND_DIR}/pnpm-lock.yaml" ]]; then
  fail "frontend/pnpm-lock.yaml is missing. Run 'nix develop -c pnpm --dir frontend install' after adding package.json."
fi

cd "${FRONTEND_DIR}"
pnpm install --frozen-lockfile
pnpm run build "$@"

printf 'frontend dist: %s\n' "${FRONTEND_DIR}/dist"
