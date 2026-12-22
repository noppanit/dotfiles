{ user, ... }:

{
  # Determinate already manages the Nix daemon, so nix-darwin shouldn't.
  nix.enable = false;

  nixpkgs.config.allowUnfree = true;
  nixpkgs.hostPlatform = "aarch64-darwin"; # use x86_64-darwin for Intel CPU

  system.primaryUser = user;
  users.users.${user} = {
    home = "/Users/${user}";
  };
  system.stateVersion = 6;

  # Let Touch ID authenticate `sudo` (so `./rebuild.sh` doesn't need a typed
  # password). Note: Touch ID still can't authenticate over SSH or inside
  # tmux/screen, so a password prompt is the fallback there.
  security.pam.services.sudo_local.touchIdAuth = true;

  # Deliberately no system.defaults block: this repo mirrors this Mac as it
  # already is, not a fresh opinionated setup. Add entries here if you want
  # Nix to start managing specific macOS UI defaults (dark mode, dock, etc).

  nix-homebrew = {
    enable = true;
    inherit user;
    # This machine already had a standalone Homebrew install at /opt/homebrew.
    # autoMigrate lets nix-homebrew adopt it: it replaces the git-managed
    # Homebrew core with a nix-managed one, but keeps every already-installed
    # formula/cask in place.
    autoMigrate = true;
  };
  homebrew = {
    enable = true;
    onActivation.autoUpdate = true;
    onActivation.upgrade = true;
    # Deliberately no onActivation.cleanup = "zap" here. That setting removes
    # any brew package/cask not listed below on every switch. Turn it on once
    # you've confirmed the lists below are the complete, correct set you want.
    brews = [
      # what `brew leaves` reported on this machine, unchanged
      "cairo"
      "fswatch"
      "gh"
      "git"
      "git-lfs"
      "jupyterlab"
      "libomp"
      "ollama"
      "python@3.13"
      "rbenv"
      "rustup"
      "sshpass"
      "telnet"
      "uv"
      "vim"
      "watch"
      "wget"
      # newly added
      "herdr"          # terminal agent multiplexer, https://herdr.dev
      "pi-coding-agent" # Pi coding agent CLI, https://pi.dev
      "rtk"             # compresses command output for agents, https://github.com/rtk-ai/rtk
    ];
    casks = [
      "wezterm"
      "claude-code" # Claude Code CLI, https://claude.com/product/claude-code
      "codex"       # OpenAI Codex CLI, https://github.com/openai/codex
      "blender"     # 3D creation suite, https://www.blender.org
      "openwhispr"  # free/open-source local speech-to-text with global hotkey, https://openwhispr.com
    ];
  };
}
