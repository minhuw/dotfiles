#!/bin/sh
# Bootstrap a Linux machine with minhuw's dotfiles, fish, mise, and core CLIs.
# Usage: sh -c "$(curl -fsLS https://boost.minhuw.dev)"
# Env:
#   DOTFILES_REPO=minhuw       chezmoi repo spec (default: minhuw)
#   SKIP_SYSTEM_PACKAGES=1     skip apt/dnf/pacman/apk installation
set -eu

log() {
  printf '\033[1;34m==>\033[0m %s\n' "$*"
}

warn() {
  printf '\033[1;33mwarn:\033[0m %s\n' "$*" >&2
}

die() {
  printf '\033[1;31merror:\033[0m %s\n' "$*" >&2
  exit 1
}

os="$(uname -s)"
if [ "$os" != "Linux" ]; then
  die "boost.minhuw.dev is currently Linux-only (detected: $os)"
fi

DOTFILES_REPO="${DOTFILES_REPO:-minhuw}"
SKIP_SYSTEM_PACKAGES="${SKIP_SYSTEM_PACKAGES:-0}"

install_system_packages() {
  if [ "$SKIP_SYSTEM_PACKAGES" = "1" ]; then
    log "SKIP_SYSTEM_PACKAGES=1; skipping system packages"
    return 0
  fi

  need_pkg=0
  for cmd in curl git unzip xz; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
      need_pkg=1
      break
    fi
  done

  if [ "$need_pkg" -eq 0 ]; then
    return 0
  fi

  SUDO=""
  if [ "$(id -u)" -eq 0 ]; then
    SUDO=""
  elif command -v sudo >/dev/null 2>&1; then
    if sudo -n true 2>/dev/null || [ -t 0 ]; then
      SUDO="sudo"
    else
      warn "sudo requires a password and stdin is not interactive; skipping system packages (git/unzip/xz)"
      return 0
    fi
  else
    warn "not root and sudo is unavailable; skipping system packages"
    return 0
  fi

  if command -v apt-get >/dev/null 2>&1; then
    log "Installing base packages via apt-get (ca-certificates, curl, git, unzip, xz-utils)..."
    if ! $SUDO env DEBIAN_FRONTEND=noninteractive apt-get update -qq ||
       ! $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq ca-certificates curl git unzip xz-utils; then
      warn "apt-get install failed; continuing with user-space setup"
    fi
  elif command -v dnf >/dev/null 2>&1; then
    log "Installing base packages via dnf (ca-certificates, curl, git, unzip, xz)..."
    if ! $SUDO dnf install -y ca-certificates curl git unzip xz; then
      warn "dnf install failed; continuing with user-space setup"
    fi
  elif command -v pacman >/dev/null 2>&1; then
    log "Installing base packages via pacman (ca-certificates, curl, git, unzip, xz)..."
    if ! $SUDO pacman -Sy --noconfirm --needed ca-certificates curl git unzip xz; then
      warn "pacman install failed; continuing with user-space setup"
    fi
  elif command -v apk >/dev/null 2>&1; then
    log "Installing base packages via apk (ca-certificates, curl, git, unzip, xz)..."
    if ! $SUDO apk add --no-cache ca-certificates curl git unzip xz; then
      warn "apk add failed; continuing with user-space setup"
    fi
  else
    warn "no supported package manager (apt-get/dnf/pacman/apk) found; skipping system packages"
  fi
}

install_system_packages

command -v curl >/dev/null 2>&1 || die "curl is required but not installed"
command -v git >/dev/null 2>&1 || die "git is required but not installed"

mkdir -p "$HOME/.local/bin"
export PATH="$HOME/.local/bin:$HOME/.local/share/mise/shims:$PATH"

if ! command -v chezmoi >/dev/null 2>&1; then
  log "Installing chezmoi into $HOME/.local/bin..."
  sh -c "$(curl -fsLS get.chezmoi.io)" -- -b "$HOME/.local/bin"
fi

if [ -d "$HOME/.local/share/chezmoi/.git" ]; then
  log "Updating existing chezmoi dotfiles..."
  chezmoi update --init --apply
else
  log "Initializing chezmoi dotfiles ($DOTFILES_REPO)..."
  chezmoi init --apply "$DOTFILES_REPO"
fi

log "Bootstrap complete!"
if command -v fish >/dev/null 2>&1; then
  fish_path="$(command -v fish)"
  printf '  Start fish now:       exec %s\n' "$fish_path"
  if [ "${SHELL:-}" != "$fish_path" ]; then
    if [ -r /etc/shells ] && grep -qx "$fish_path" /etc/shells; then
      printf '  Set as default shell: chsh -s %s\n' "$fish_path"
    else
      printf '  Set as default shell: echo %s | sudo tee -a /etc/shells && chsh -s %s\n' "$fish_path" "$fish_path"
    fi
  fi
else
  printf '  Tools installed under %s and %s\n' "$HOME/.local/bin" "$HOME/.local/share/mise/shims"
fi
