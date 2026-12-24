# Ubuntu on WSL2: what Homebrew provides on the Mac (configuration.nix), plus Windows glue.
{ config, lib, pkgs, unstable, ... }:

{
  targets.genericLinux.enable = true;

  home.packages = (with pkgs; [
    gh
    git
    git-lfs
    nodejs # npx, used to install the agent skills
    uv
  ]) ++ (with unstable; [
    herdr
    pi-coding-agent
    claude-code
    codex
    rtk
  ]);

  # uv installs google-colab-cli and agent-reach here.
  home.sessionPath = [ "$HOME/.local/bin" ];

  # The macOS commands, mapped to their Windows equivalents.
  programs.zsh.shellAliases = {
    pbcopy = "clip.exe";
    pbpaste = "powershell.exe -NoProfile -Command Get-Clipboard";
    open = "explorer.exe";
  };
}
