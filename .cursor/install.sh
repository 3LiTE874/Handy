#!/usr/bin/env bash
# Idempotent bootstrap for the Handy Cloud Agent development environment.
#
# Handy is a Tauri 2 desktop app (Rust backend + React/TypeScript frontend,
# built with Bun). Building on Linux needs GTK/WebKit, ALSA, Vulkan + a GLSL
# compiler (for whisper.cpp's Vulkan backend), an ONNX-capable toolchain, and
# the usual autotools/cmake/clang used by native -sys crates.
#
# Safe to run repeatedly: every step checks before doing work.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "==> Installing Linux system build dependencies (apt)"
export DEBIAN_FRONTEND=noninteractive
sudo apt-get update -y
sudo apt-get install -y --no-install-recommends \
  build-essential pkg-config \
  libssl-dev \
  libasound2-dev \
  libgtk-3-dev libwebkit2gtk-4.1-dev libayatana-appindicator3-dev librsvg2-dev \
  libgtk-layer-shell0 libgtk-layer-shell-dev \
  libvulkan-dev vulkan-tools mesa-vulkan-drivers glslc \
  clang libclang-dev cmake \
  libevdev-dev autoconf automake libtool autoconf-archive \
  patchelf \
  xvfb

# whisper.cpp / other -sys crates invoke the C/C++ compiler via cmake and the
# `cc` crate. The base image ships `cc`/`c++` pointing at clang, whose default
# link step cannot find libstdc++ (its linker symlink lives only in gcc's
# private dir). Point the compiler alternatives at gcc/g++, which resolve it.
if command -v gcc >/dev/null && command -v g++ >/dev/null; then
  echo "==> Selecting gcc/g++ as the default cc/c++"
  sudo update-alternatives --set cc /usr/bin/gcc || true
  sudo update-alternatives --set c++ /usr/bin/g++ || true
fi

# The repo's dependencies require a Rust edition2024-capable toolchain
# (>= 1.85). The base image may pin an older default, so ensure latest stable.
if command -v rustup >/dev/null; then
  echo "==> Ensuring latest stable Rust toolchain"
  rustup toolchain install stable --profile minimal --no-self-update
  rustup default stable
fi

# Install Bun (package manager + task runner used by this project).
if ! command -v bun >/dev/null 2>&1 && [ ! -x "$HOME/.bun/bin/bun" ]; then
  echo "==> Installing Bun"
  curl -fsSL https://bun.sh/install | bash
fi
export PATH="$HOME/.bun/bin:$PATH"

echo "==> Installing frontend dependencies (bun install)"
cd "$REPO_ROOT"
bun install

# Download the Silero VAD model required at runtime by the transcription
# pipeline. Only fetch it if missing.
VAD_MODEL="$REPO_ROOT/src-tauri/resources/models/silero_vad_v4.onnx"
if [ ! -f "$VAD_MODEL" ]; then
  echo "==> Downloading Silero VAD model"
  mkdir -p "$(dirname "$VAD_MODEL")"
  curl -fSL -o "$VAD_MODEL" https://blob.handy.computer/silero_vad_v4.onnx
fi

echo "==> Bootstrap complete."
echo "    Frontend dev server: bun run dev"
echo "    Full app (needs a display): bun run tauri dev"
