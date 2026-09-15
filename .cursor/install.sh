#!/usr/bin/env bash
# Idempotent Cloud Agent bootstrap for Handy (Tauri + Rust + React/TS).
# Installs Linux system libraries, Bun, a modern Rust toolchain, and JS deps.
set -euo pipefail

echo "==> Installing Linux system dependencies for Tauri"
export DEBIAN_FRONTEND=noninteractive
sudo apt-get update -y
sudo apt-get install -y --no-install-recommends \
  build-essential \
  libasound2-dev \
  libevdev-dev \
  pkg-config \
  libssl-dev \
  libvulkan-dev \
  vulkan-tools \
  glslc \
  libgtk-3-dev \
  libwebkit2gtk-4.1-dev \
  libayatana-appindicator3-dev \
  librsvg2-dev \
  libgtk-layer-shell0 \
  libgtk-layer-shell-dev \
  patchelf \
  cmake \
  xvfb

echo "==> Selecting GCC as the C/C++ compiler"
# The base image defaults the c++/cc alternatives to clang, which cannot find
# -lstdc++ when building whisper.cpp. GCC links libstdc++ correctly.
if [ -x /usr/bin/g++ ]; then sudo update-alternatives --set c++ /usr/bin/g++ || true; fi
if [ -x /usr/bin/gcc ]; then sudo update-alternatives --set cc /usr/bin/gcc || true; fi

echo "==> Ensuring Bun is installed"
if ! command -v bun >/dev/null 2>&1; then
  curl -fsSL https://bun.sh/install | bash
fi
export BUN_INSTALL="${BUN_INSTALL:-$HOME/.bun}"
export PATH="$BUN_INSTALL/bin:$PATH"
bun --version

echo "==> Ensuring a modern Rust toolchain (>= 1.85 for edition2024 deps)"
# Some transitive crates require the 2024 edition, unavailable before Rust 1.85.
if command -v rustup >/dev/null 2>&1; then
  rustup toolchain install stable --profile minimal
  rustup default stable
  # rustfmt is used by bindgen (whisper-rs-sys) to format generated bindings.
  rustup component add rustfmt || true
fi
rustc --version
cargo --version

echo "==> Installing JavaScript dependencies"
cd "$(dirname "$0")/.."
bun install

echo "==> Bootstrap complete"
