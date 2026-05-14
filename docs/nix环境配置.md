# Nix 环境配置

本项目使用 `flake.nix` 作为唯一工具链入口。开发、构建、交叉编译、前端打包和发布包组装都应优先通过 Nix 执行，避免依赖宿主机手动安装 Rust、Node.js、pnpm 或 RISC-V 交叉编译器。

## 基础入口

进入开发环境：

```sh
nix develop
```

进入后会自动设置 RISC-V musl 交叉编译相关环境变量：

- `CARGO_BUILD_TARGET=riscv64gc-unknown-linux-musl`
- `CARGO_TARGET_RISCV64GC_UNKNOWN_LINUX_MUSL_LINKER=riscv64-unknown-linux-musl-gcc`
- `CC_riscv64gc_unknown_linux_musl=riscv64-unknown-linux-musl-gcc`
- `AR_riscv64gc_unknown_linux_musl=riscv64-unknown-linux-musl-ar`
- `PKG_CONFIG_ALLOW_CROSS=1`
- `RUST_SRC_PATH` 指向 Nix 提供的 Rust 源码

## Nix 提供的工具

### Rust 后端工具链

- `rustc` / `cargo`：Rust stable 工具链。
- `rustfmt`：Rust 代码格式化。
- `clippy`：Rust 静态检查。
- `rust-src`：标准库源码，供 IDE、rust-analyzer 和交叉编译辅助使用。
- `rust-analyzer`：Rust 语言服务器。
- Rust target：`riscv64gc-unknown-linux-musl`。
- RISC-V musl C 工具链：来自 `pkgsCross.riscv64-musl`，包含 `riscv64-unknown-linux-musl-gcc`、`riscv64-unknown-linux-musl-ar` 等。

### 前端工具链

- `node`：Node.js 22。
- `pnpm`：前端依赖安装和构建命令入口。

### SQLite 与构建辅助工具

- `sqlite3`：本地检查 SQLite 数据库和 schema。
- `pkg-config`：原生库探测；交叉编译时允许 cross pkg-config。
- `brotli`：静态资源 Brotli 压缩工具。
- `gzip`：静态资源 gzip 压缩工具。
- `tar`：发布包归档工具。

### 脚本与 Nix 维护工具

- `bash`：项目脚本运行环境。
- `coreutils`、`findutils`、`gnugrep`、`gnused`：脚本依赖的基础 Unix 工具。
- `shellcheck`：Shell 脚本静态检查。
- `shfmt`：Shell 脚本格式化检查。
- `nixfmt`：`flake.nix` 格式化工具。

## 封装的 Nix 指令

### `nix run .#build-backend-riscv64`

封装脚本：

```text
scripts/build-backend-riscv64.sh
```

作用：

- 检查 `backend/Cargo.toml` 是否存在。
- 检查 `backend/Cargo.lock` 是否存在，保证构建可复现。
- 设置 `riscv64gc-unknown-linux-musl` 作为 Rust 构建目标。
- 设置 `riscv64-unknown-linux-musl-gcc` 作为 linker。
- 执行：

```sh
cargo build --locked --release --target riscv64gc-unknown-linux-musl
```

预期产物：

```text
backend/target/riscv64gc-unknown-linux-musl/release/itcs-web
```

当前 `backend/` 还没有 Rust crate 时，该命令会快速失败并提示缺少 `backend/Cargo.toml` 或 `backend/Cargo.lock`。

### `nix run .#build-frontend`

封装脚本：

```text
scripts/build-frontend.sh
```

作用：

- 检查 `frontend/package.json` 是否存在。
- 检查 `frontend/pnpm-lock.yaml` 是否存在，保证依赖版本可复现。
- 执行：

```sh
pnpm install --frozen-lockfile
pnpm run build
```

预期产物：

```text
frontend/dist/
```

当前 `frontend/` 还没有 Vue/Vite 项目时，该命令会快速失败并提示缺少 `frontend/package.json` 或 `frontend/pnpm-lock.yaml`。

### `nix run .#package-duo256m`

封装脚本：

```text
scripts/package-duo256m.sh
```

作用：

- 检查后端二进制是否已经存在。
- 检查前端 `dist` 是否已经存在。
- 组装 Duo256M 部署目录：

```text
release/itcs-web-duo256m/
  usr/bin/itcs-web
  usr/share/itcs-web/www/
  etc/itcs-web/config.toml
  etc/init.d/S90itcs-web
```

- 打包生成：

```text
release/itcs-web-duo256m.tar.gz
```

如果存在 `deploy/config.toml` 或 `deploy/itcs-web.init`，脚本会优先使用这些文件；否则使用脚本内置的默认配置和 SysV init 脚本。

## 检查与格式化

### `nix flake check`

用于验证 flake、脚本和工具链。当前包含两个 check：

- `shell-scripts`：运行 `shellcheck`，并用 `shfmt -i 2 -d` 检查脚本格式。
- `toolchain-smoke`：验证 `rustc`、`cargo`、Rust RISC-V target、`rust-analyzer`、`node`、`pnpm`、`sqlite3`、`pkg-config`、`brotli`、`gzip`、`tar`、`riscv64-unknown-linux-musl-gcc` 均可用。

### `nix fmt`

项目 flake 将 formatter 设置为 `nixfmt`，因此可以使用：

```sh
nix fmt
```

格式化 `flake.nix`。

Shell 脚本格式化可在 Nix 环境中执行：

```sh
nix develop -c shfmt -i 2 -w scripts/build-backend-riscv64.sh scripts/build-frontend.sh scripts/package-duo256m.sh
```

## 推荐工作流

首次进入开发环境：

```sh
nix develop
```

后端源码就位后：

```sh
nix run .#build-backend-riscv64
```

前端源码就位后：

```sh
nix run .#build-frontend
```

后端和前端产物都存在后：

```sh
nix run .#package-duo256m
```

提交前检查：

```sh
nix flake check
```
