#!/usr/bin/env bash
set -euo pipefail

TARGET="riscv64gc-unknown-linux-musl"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
BACKEND_BIN="${REPO_ROOT}/backend/target/${TARGET}/release/itcs-web"
FRONTEND_DIST="${REPO_ROOT}/frontend/dist"
RELEASE_ROOT="${REPO_ROOT}/release"
STAGING_DIR="${RELEASE_ROOT}/itcs-web-duo256m"
ARCHIVE="${RELEASE_ROOT}/itcs-web-duo256m.tar.gz"

fail() {
  printf 'error: %s\n' "$*" >&2
  exit 2
}

if [[ ! -x "${BACKEND_BIN}" ]]; then
  fail "backend binary is missing at backend/target/${TARGET}/release/itcs-web. Run 'nix run .#build-backend-riscv64' first."
fi

if [[ ! -d "${FRONTEND_DIST}" ]]; then
  fail "frontend/dist is missing. Run 'nix run .#build-frontend' first."
fi

rm -rf "${STAGING_DIR}"
mkdir -p \
  "${STAGING_DIR}/usr/bin" \
  "${STAGING_DIR}/usr/share/itcs-web/www" \
  "${STAGING_DIR}/etc/init.d" \
  "${STAGING_DIR}/etc/itcs-web"

cp "${BACKEND_BIN}" "${STAGING_DIR}/usr/bin/itcs-web"
cp -R "${FRONTEND_DIST}/." "${STAGING_DIR}/usr/share/itcs-web/www/"

if [[ -f "${REPO_ROOT}/deploy/config.toml" ]]; then
  cp "${REPO_ROOT}/deploy/config.toml" "${STAGING_DIR}/etc/itcs-web/config.toml"
else
  cat >"${STAGING_DIR}/etc/itcs-web/config.toml" <<'CONFIG'
[server]
host = "0.0.0.0"
port = 8080
static_dir = "/usr/share/itcs-web/www"

[security]
admin_token = ""
allow_lan_only = true

[storage]
database_path = "/var/lib/itcs-web/itcs.sqlite3"
memory_window_seconds = 1800
flush_interval_seconds = 60
flush_batch_size = 300
retention_days = 7

[collectors.system]
enabled = true
interval_seconds = 5
CONFIG
fi

if [[ -f "${REPO_ROOT}/deploy/itcs-web.init" ]]; then
  cp "${REPO_ROOT}/deploy/itcs-web.init" "${STAGING_DIR}/etc/init.d/S90itcs-web"
else
  cat >"${STAGING_DIR}/etc/init.d/S90itcs-web" <<'INIT'
#!/bin/sh

case "$1" in
  start)
    mkdir -p /var/lib/itcs-web
    /usr/bin/itcs-web >> /var/log/itcs-web.log 2>&1 &
    echo $! > /var/run/itcs-web.pid
    ;;
  stop)
    if [ -f /var/run/itcs-web.pid ]; then
      kill "$(cat /var/run/itcs-web.pid)"
      rm -f /var/run/itcs-web.pid
    fi
    ;;
  restart)
    "$0" stop
    sleep 1
    "$0" start
    ;;
  *)
    echo "Usage: $0 {start|stop|restart}"
    exit 1
    ;;
esac
INIT
fi

chmod 0755 "${STAGING_DIR}/usr/bin/itcs-web" "${STAGING_DIR}/etc/init.d/S90itcs-web"

mkdir -p "${RELEASE_ROOT}"
tar -C "${STAGING_DIR}" -czf "${ARCHIVE}" .

printf 'release archive: %s\n' "${ARCHIVE}"
