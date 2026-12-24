#!/usr/bin/env bash
# Takes a fresh Ubuntu on WSL2 to the built setup. Run it through ../bootstrap.sh.
# Safe to run again. Use ./rebuild.sh for later changes.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"

if ! grep -qi microsoft /proc/version; then
  echo "error: this is meant for Ubuntu on WSL2, not other Linux machines." >&2
  exit 1
fi
if [ "$(id -u)" -eq 0 ]; then
  echo "error: run this as your normal user, not root or with sudo." >&2
  exit 1
fi
case "$DIR" in
  /mnt/*)
    echo "error: clone the repo inside Ubuntu (for example ~/code/dotfiles), not on the Windows drive." >&2
    exit 1
    ;;
esac
export USER="${USER:-$(id -un)}"

echo "==> Step 1: systemd"
if [ ! -d /run/systemd/system ]; then
  if grep -qs '^\[boot\]' /etc/wsl.conf; then
    echo "    Set systemd=true under [boot] in /etc/wsl.conf."
  else
    printf '[boot]\nsystemd=true\n' | sudo tee -a /etc/wsl.conf >/dev/null
  fi
  echo "    Now run 'wsl --shutdown' in PowerShell, reopen Ubuntu and run ./bootstrap.sh again."
  exit 1
fi

echo "==> Step 2: Ubuntu packages (zsh, SSH server)"
sudo apt-get update
sudo apt-get install -y curl git openssh-server vim zsh
sudo systemctl enable --now ssh

echo "==> Step 3: Determinate Nix"
NIX_PROFILE=/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
if ! command -v nix >/dev/null 2>&1 && [ ! -e "$NIX_PROFILE" ]; then
  curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix \
    | sh -s -- install --no-confirm
fi
if ! command -v nix >/dev/null 2>&1; then
  # shellcheck disable=SC1090
  . "$NIX_PROFILE"
fi

echo "==> Step 4: symlink this repo to ~/.dotfiles and build"
ln -sfn "$DIR" "$HOME/.dotfiles"
git -C "$DIR" config core.hooksPath .githooks # secret scan before each commit
mkdir -p "$HOME/.local/state/nix/profiles" # home-manager fails on a fresh machine without it
nix run "$HOME/.dotfiles#home-manager" -- \
  switch --flake "$HOME/.dotfiles#wsl" --impure -b hm-backup

echo "==> Step 5: zsh as the login shell"
sudo chsh -s /usr/bin/zsh "$USER"

echo "==> Step 6: Vim plugins"
if [ ! -d "$HOME/.vim/bundle/Vundle.vim" ]; then
  git clone --depth 1 https://github.com/VundleVim/Vundle.vim "$HOME/.vim/bundle/Vundle.vim"
  vim -u "$HOME/.vimrc" +PluginInstall +qall </dev/tty ||
    echo "    Some plugins did not install; run :PluginInstall in vim."
fi

echo "==> Step 7: Tailscale, to reach this machine from your other ones"
if ! command -v tailscale >/dev/null 2>&1; then
  curl -fsSL https://tailscale.com/install.sh | sh
fi
if ! tailscale status >/dev/null 2>&1; then
  sudo tailscale up
fi

echo "==> Done. Close this window and open WezTerm again. Use ./rebuild.sh for future changes."
