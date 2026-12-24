#!/usr/bin/env bash
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
if [ -e "$HOME/.dotfiles" ] && [ ! -L "$HOME/.dotfiles" ]; then
  echo "error: ~/.dotfiles exists and is not a symlink; move it aside before running this script." >&2
  exit 1
fi
ln -sfn "$DIR" ~/.dotfiles
git -C "$DIR" config core.hooksPath .githooks
if [ "$(uname -s)" = Linux ]; then
  exec nix run "$HOME/.dotfiles#home-manager" -- \
    switch --flake "$HOME/.dotfiles#wsl" --impure -b hm-backup
fi
exec sudo darwin-rebuild switch --flake ~/.dotfiles#mac
