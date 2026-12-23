#!/usr/bin/env bash
set -euo pipefail

# Installs system dependencies, Neovim plugins, Mason tools and Treesitter
# parsers for this LazyVim-based configuration.
# Supported package managers: apt, dnf, pacman, brew.
#
# Usage:
#   ./install.sh               # full install
#   ./install.sh --no-sync     # system dependencies only
#   ./install.sh --skip-font   # do not install a Nerd Font
#   ./install.sh --skip-dart   # do not install the Dart SDK

NO_SYNC=0
SKIP_FONT=0
SKIP_DART=0
for arg in "$@"; do
  case "$arg" in
    --no-sync) NO_SYNC=1 ;;
    --skip-font) SKIP_FONT=1 ;;
    --skip-dart) SKIP_DART=1 ;;
    -h|--help)
      sed -n '1,16p' "$0"
      exit 0
      ;;
    *)
      echo "Unknown argument: $arg" >&2
      exit 1
      ;;
  esac
done

info() { printf '\033[1;34m[info]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[ok]\033[0m %s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }

SUDO=""
if [ "$(id -u)" -ne 0 ]; then
  if have sudo; then SUDO="sudo"; else warn "sudo not found; package installs may fail"; fi
fi

detect_pm() {
  if have apt-get; then echo apt
  elif have dnf; then echo dnf
  elif have pacman; then echo pacman
  elif have brew; then echo brew
  else echo unknown
  fi
}

PM="$(detect_pm)"
info "Detected package manager: $PM"

install_apt_pkgs() {
  $SUDO apt-get update
  $SUDO apt-get install -y \
    git curl ca-certificates unzip tar gzip xz-utils \
    build-essential gcc g++ make pkg-config \
    ripgrep fd-find fzf \
    python3 python3-pip python3-venv \
    nodejs npm \
    golang-go \
    default-jdk \
    cargo rustc \
    luarocks \
    sqlite3 libsqlite3-dev \
    xclip xsel wl-clipboard \
    tree jq \
    fontconfig \
    imagemagick ghostscript wordnet
}

install_dnf_pkgs() {
  $SUDO dnf install -y \
    git curl ca-certificates unzip tar gzip xz \
    @development-tools gcc gcc-c++ make pkgconf-pkg-config \
    ripgrep fd-find fzf \
    python3 python3-pip \
    nodejs npm \
    golang \
    java-latest-openjdk-devel \
    cargo rust \
    luarocks \
    sqlite sqlite-devel \
    xclip wl-clipboard xsel \
    tree jq \
    fontconfig \
    ImageMagick ghostscript wordnet
}

install_pacman_pkgs() {
  $SUDO pacman -Sy --needed --noconfirm \
    git curl ca-certificates unzip tar gzip xz \
    base-devel gcc make pkgconf \
    ripgrep fd fzf \
    python python-pip \
    nodejs npm \
    go \
    jdk-openjdk \
    rust cargo \
    luarocks \
    sqlite \
    xclip wl-clipboard xsel \
    tree jq \
    fontconfig \
    imagemagick ghostscript wordnet
}

install_brew_pkgs() {
  brew update
  brew install \
    git curl unzip gnu-tar gzip xz \
    ripgrep fd fzf \
    python node go openjdk rust luarocks \
    sqlite xclip tree jq \
    imagemagick ghostscript wordnet \
    lazygit neovim
}

install_packages() {
  case "$PM" in
    apt)   install_apt_pkgs ;;
    dnf)   install_dnf_pkgs ;;
    pacman) install_pacman_pkgs ;;
    brew)  install_brew_pkgs ;;
    *) warn "Unsupported package manager. Install dependencies manually (see README.md)." ;;
  esac

  if have fdfind && ! have fd; then
    if [ -n "$SUDO" ] && [ -d /usr/local/bin ]; then
      $SUDO ln -sf "$(command -v fdfind)" /usr/local/bin/fd
      ok "Linked fdfind -> /usr/local/bin/fd"
    else
      mkdir -p "$HOME/.local/bin"
      ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd"
      warn "Linked fdfind -> ~/.local/bin/fd; ensure ~/.local/bin is on PATH"
    fi
  fi
}

need_neovim_upgrade() {
  if ! have nvim; then return 0; fi
  local version major minor
  version="$(nvim --version | head -n 1)"
  major="$(printf '%s\n' "$version" | sed -E 's/.*NVIM v([0-9]+)\.([0-9]+).*/\1/')"
  minor="$(printf '%s\n' "$version" | sed -E 's/.*NVIM v([0-9]+)\.([0-9]+).*/\2/')"
  [ -z "$major" ] && return 1
  [ "$major" -lt 0 ] && return 1
  [ "$major" -eq 0 ] && [ "$minor" -lt 11 ] && return 0
  return 1
}

install_neovim() {
  if ! need_neovim_upgrade; then
    ok "Neovim already up to date: $(nvim --version | head -n 1)"
    return
  fi

  case "$PM" in
    brew)
      brew install neovim
      ;;
    apt|dnf|pacman)
      info "Installing latest stable Neovim from GitHub release..."
      local os arch tmp
      os="$(uname -s | tr '[:upper:]' '[:lower:]')"
      arch="$(uname -m)"
      case "$arch" in
        x86_64|amd64) arch="x86_64" ;;
        aarch64|arm64) arch="arm64" ;;
        *) warn "Unsupported arch for Neovim tarball: $arch"; return ;;
      esac
      tmp="$(mktemp -d)"
      curl -fsSL "https://github.com/neovim/neovim/releases/latest/download/nvim-${os}-${arch}.tar.gz" -o "$tmp/nvim.tar.gz"
      $SUDO rm -rf "/opt/nvim-${os}-${arch}"
      $SUDO tar -C /opt -xzf "$tmp/nvim.tar.gz"
      $SUDO ln -sf "/opt/nvim-${os}-${arch}/bin/nvim" /usr/local/bin/nvim
      rm -rf "$tmp"
      ok "Installed $(/usr/local/bin/nvim --version | head -n 1)"
      ;;
    *)
      warn "Install Neovim >= 0.11 manually: https://github.com/neovim/neovim/releases"
      ;;
  esac
}

install_lazygit() {
  if have lazygit; then
    ok "lazygit already installed"
    return
  fi
  case "$PM" in
    brew)
      brew install lazygit
      ;;
    pacman)
      $SUDO pacman -S --needed --noconfirm lazygit
      ;;
    apt|dnf)
      info "Installing lazygit from GitHub release..."
      local version arch tmp
      version="$(curl -fsSL "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" | grep -Po '"tag_name": *"v\K[^"]*' || true)"
      if [ -z "$version" ]; then
        warn "Could not determine latest lazygit version; install manually."
        return
      fi
      arch="$(uname -m)"
      case "$arch" in
        x86_64|amd64) arch="x86_64" ;;
        aarch64|arm64) arch="arm64" ;;
        *) warn "Unsupported arch for lazygit: $arch"; return ;;
      esac
      tmp="$(mktemp -d)"
      curl -fsSL "https://github.com/jesseduffield/lazygit/releases/download/v${version}/lazygit_${version}_Linux_${arch}.tar.gz" -o "$tmp/lazygit.tar.gz"
      tar -C "$tmp" -xf "$tmp/lazygit.tar.gz" lazygit
      $SUDO install -m 755 "$tmp/lazygit" /usr/local/bin/lazygit
      rm -rf "$tmp"
      ok "Installed lazygit v$version"
      ;;
  esac
}

install_tree_sitter_cli() {
  if have tree-sitter; then
    ok "tree-sitter CLI already installed"
    return
  fi
  if have npm; then
    info "Installing tree-sitter-cli via npm..."
    if ! npm install -g tree-sitter-cli 2>/dev/null; then
      $SUDO npm install -g tree-sitter-cli || warn "Could not install tree-sitter-cli (optional)"
    fi
  elif have cargo; then
    info "Installing tree-sitter-cli via cargo..."
    cargo install tree-sitter-cli || warn "Could not install tree-sitter-cli (optional)"
  else
    warn "tree-sitter-cli not installed (optional; install via npm or cargo)"
  fi
}

install_nerd_font() {
  if [ "$SKIP_FONT" -eq 1 ]; then
    info "Skipping Nerd Font install (--skip-font)"
    return
  fi
  if have fc-list && fc-list | grep -qi "Nerd Font"; then
    ok "Nerd Font already installed"
    return
  fi
  info "Installing JetBrainsMono Nerd Font..."
  local font_dir tmp
  font_dir="$HOME/.local/share/fonts/JetBrainsMonoNerdFont"
  tmp="$(mktemp -d)"
  curl -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz" -o "$tmp/font.tar.xz"
  mkdir -p "$font_dir"
  tar -C "$font_dir" -xJf "$tmp/font.tar.xz"
  rm -rf "$tmp"
  if have fc-cache; then fc-cache -f "$font_dir"; fi
  ok "Installed JetBrainsMono Nerd Font in $font_dir (select it in your terminal)"
}

install_dart_sdk() {
  if [ "$SKIP_DART" -eq 1 ]; then
    info "Skipping Dart SDK install (--skip-dart)"
    return
  fi
  if have dart || have flutter; then
    ok "Dart/Flutter already installed"
    return
  fi
  local arch sdk_arch dest tmp
  arch="$(uname -m)"
  case "$arch" in
    x86_64|amd64) sdk_arch="x64" ;;
    aarch64|arm64) sdk_arch="arm64" ;;
    *) warn "Unsupported arch for Dart SDK: $arch; install manually: https://dart.dev/get-dart"; return ;;
  esac
  dest="$HOME/.local/opt/dart-sdk"
  if [ -x "$dest/bin/dart" ]; then
    ok "Dart SDK already installed in $dest"
    return
  fi
  info "Installing Dart SDK ($sdk_arch)..."
  tmp="$(mktemp -d)"
  curl -fsSL "https://storage.googleapis.com/dart-archive/channels/stable/release/latest/sdk/dartsdk-linux-${sdk_arch}-release.zip" -o "$tmp/dart.zip"
  mkdir -p "$HOME/.local/opt"
  unzip -q "$tmp/dart.zip" -d "$HOME/.local/opt"
  rm -rf "$tmp"
  mkdir -p "$HOME/.local/bin"
  ln -sf "$dest/bin/dart" "$HOME/.local/bin/dart"
  ok "Installed Dart SDK in $dest"
  warn "Ensure ~/.local/bin is on PATH for dartls to find dart"
}

prepare_runtime_dirs() {
  mkdir -p "$HOME/.local/bin"
  mkdir -p "$HOME/github/dotfiles-latest/dictionaries"
  mkdir -p "$HOME/.config"
}

sync_plugins() {
  if [ "$NO_SYNC" -eq 1 ]; then
    info "Skipping plugin sync (--no-sync)"
    return
  fi
  if ! have nvim; then
    warn "nvim not found; skipping plugin sync"
    return
  fi
  info "Syncing Lazy.nvim plugins (headless)..."
  nvim --headless "+Lazy! sync" +qa || warn "Plugin sync reported errors; open nvim to inspect"
  ok "Plugin sync completed"

  info "Installing Mason LSPs, formatters and linters (headless)..."
  nvim --headless '+lua require("lazy").load({ plugins = { "LazyVim" } }); local pkgs = {}; local seen = {}; local function add(p) if p and not seen[p] then seen[p] = true; table.insert(pkgs, p) end end; for _, p in ipairs((LazyVim.opts("mason.nvim") or {}).ensure_installed or {}) do add(p) end; local map = require("mason-lspconfig.mappings").get_mason_map().lspconfig_to_package; for s, v in pairs((LazyVim.opts("nvim-lspconfig") or {}).servers or {}) do if not (type(v) == "table" and v.enabled == false) then add(map[s]) end end; for _, p in ipairs(((LazyVim.opts("mason-lspconfig.nvim") or {}).ensure_installed) or {}) do add(p) end; if #pkgs > 0 then vim.cmd("MasonInstall " .. table.concat(pkgs, " ")) end' +qa \
    || warn "Mason install reported errors; run :Mason inside Neovim to inspect"
  ok "Mason install completed"

  info "Installing Treesitter parsers (headless)..."
  nvim --headless '+lua require("lazy").load({ plugins = { "LazyVim", "nvim-treesitter" } }); local TS = require("nvim-treesitter"); local langs = (LazyVim.opts("nvim-treesitter") or {}).ensure_installed or {}; local installed = TS.get_installed() or {}; local missing = vim.tbl_filter(function(l) return not vim.tbl_contains(installed, l) end, langs); if #missing > 0 then require("nvim-treesitter.async").arun(function() TS.install(missing, { summary = true }):await() end); vim.wait(600000, function() local now = TS.get_installed() or {}; for _, l in ipairs(missing) do if not vim.tbl_contains(now, l) then return false end end; return true end, 500) end' +qa \
    || warn "Treesitter install reported errors; run :TSUpdate inside Neovim"
  ok "Treesitter install completed"
}

main() {
  prepare_runtime_dirs
  install_packages
  install_neovim
  install_lazygit
  install_tree_sitter_cli
  install_nerd_font
  install_dart_sdk
  sync_plugins

  echo
  ok "Dependency installation finished."
  echo "Next steps:"
  echo "  1. Ensure this config is at ~/.config/nvim (this repo)."
  echo "  2. Open nvim and run :checkhealth."
  echo "  3. Run :Copilot auth to sign in to GitHub Copilot."
  echo "  4. In a Python file, press ,v to select a virtualenv."
}

main "$@"
