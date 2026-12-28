{ config, lib, pkgs, user, ... }:

let
  dotfiles = "${config.home.homeDirectory}/.dotfiles";
  inherit (pkgs.stdenv) isDarwin;
  # Homebrew's uv on the Mac, the Nix one elsewhere.
  uv = if isDarwin then "/opt/homebrew/bin/uv" else "${pkgs.uv}/bin/uv";
in

{
  home.username = user;
  home.homeDirectory = if isDarwin then "/Users/${user}" else "/home/${user}";
  home.stateVersion = "24.11";

  home.packages = with pkgs; [
    ripgrep   # fast search
    fd        # fast find
    fzf       # fuzzy finder
    jq        # json on the command line
    lazygit
    neovim
    nerd-fonts.hack # font for wezterm/nvim
  ];
  fonts.fontconfig.enable = true;

  # Matches this machine's current default; not switched to nvim.
  home.sessionVariables.EDITOR = "vim";

  programs.zsh = {
    enable = true;
    oh-my-zsh = {
      enable = true;
      theme = "robbyrussell";
      plugins = [ "git" ];
    };
    shellAliases = {
      ls = if isDarwin then "ls -G" else "ls --color=auto";
      ll = if isDarwin then "ls -lhG" else "ls -lh --color=auto";
      la = if isDarwin then "ls -lahG" else "ls -lah --color=auto";
      cc = "${lib.optionalString isDarwin "caffeinate -d "}claude --dangerously-skip-permissions";
    };
    initContent = ''
      # rbenv
      eval "$(${pkgs.rbenv}/bin/rbenv init - zsh)"

      # Local bin
      if [ -f "$HOME/.local/bin/env" ]; then
        . "$HOME/.local/bin/env"
      fi

      # Colors
      export LSCOLORS="GxFxCxDxBxEgEdabagacad"
    '';
  };

  # Edit-in-place: the real file stays in this repo, home-manager just points at it.
  home.file.".gitconfig".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.gitconfig";
  home.file.".vimrc".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.vimrc";
  home.file.".config/nvim".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/nvim";
  home.file.".config/wezterm".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/wezterm";
  home.file.".config/herdr".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/herdr";
  home.file.".pi/agent/settings.json".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.pi/agent/settings.json";
  home.file.".pi/agent/auto-model.json".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.pi/agent/auto-model.json";
  home.file.".pi/agent/extensions".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.pi/agent/extensions";

  # One global instruction file shared by every agent harness (Cursor keeps user rules in its settings UI).
  home.file.".claude/CLAUDE.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.agents/AGENTS.md";
  home.file.".codex/AGENTS.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.agents/AGENTS.md";
  home.file.".pi/agent/AGENTS.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.agents/AGENTS.md";
  home.file.".codeium/windsurf/memories/global_rules.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.agents/AGENTS.md";

  # google-colab-cli isn't packaged in nixpkgs or Homebrew, so keep it
  # installed/updated via uv on every switch instead.
  # https://github.com/googlecolab/google-colab-cli
  home.activation.installColabCli = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${uv} tool install --upgrade google-colab-cli
  '';

  # agent-reach (web/YouTube/GitHub/etc. access CLI for agents) isn't packaged anywhere, so install
  # it with uv, pinned to a release tag (not "latest") so an upstream push can't change what runs.
  # Bump the tag after reading the release. `agent-reach setup` is deliberately not run here: it
  # installs channels and writes a skill into ~/.agents/skills, so run it yourself once.
  # The PyPI package named agent-reach is a different project; never install that one.
  # https://github.com/Panniantong/agent-reach
  home.activation.installAgentReach = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${uv} tool install --force https://github.com/Panniantong/Agent-Reach/releases/download/v1.6.3/agent-reach.zip
  '';

  # Official Blender MCP server (https://www.blender.org/lab/mcp-server/), pinned to the v1.0.3
  # commit because it lets an agent run Python inside Blender. The PyPI package named blender-mcp is a
  # different, community project; never install that one. The Blender add-on is a manual step (README).
  # Mac only, like the Blender cask.
  home.activation.installBlenderMcp = lib.mkIf isDarwin (lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${uv} tool install --force "git+https://projects.blender.org/lab/blender_mcp@2cea8d566dde07fbac28a61d698909d69724e853#subdirectory=mcp"
    export PATH=/opt/homebrew/bin:$PATH
    if command -v claude >/dev/null && ! claude mcp get blender >/dev/null 2>&1; then
      run claude mcp add blender -s user -- "$HOME/.local/bin/blender-mcp"
    fi
  '');

  # The matching Blender add-on (v1.0.3, same release as the server above), installed from a
  # sha256-checked zip so nothing floats and no Lab repository or online access is needed. Enabling it
  # turns on its autostart, which listens on localhost:9876. A running Blender must be restarted to
  # load it. Mac only, like the Blender cask.
  home.activation.installBlenderMcpAddon = lib.mkIf isDarwin (lib.hm.dag.entryAfter [ "installBlenderMcp" ] ''
    blender=/Applications/Blender.app/Contents/MacOS/Blender
    if [ -x "$blender" ]; then
      dir=$(mktemp -d)
      zip="$dir/mcp-1.0.3.zip"
      if /usr/bin/curl -fsSL -o "$zip" https://projects.blender.org/lab/blender_mcp/releases/download/v1.0.3/mcp-1.0.3.zip \
        && [ "$(/usr/bin/shasum -a 256 "$zip" | cut -d' ' -f1)" = a7a9da816192502e5a0a202a396444e266b47d8fc4f74ad4698048bd43040707 ]; then
        run "$blender" -b --command extension install-file -r user_default -e "$zip"
        # -e enables it only for that background run; save the preference so it stays on.
        run "$blender" -b --python-expr 'import addon_utils, bpy; addon_utils.enable("bl_ext.user_default.mcp", default_set=True, persistent=True); bpy.ops.wm.save_userpref()'
      else
        echo "Blender MCP add-on: download or sha256 check failed, not installing" >&2
      fi
      rm -rf "$dir"
    fi
  '');

  # Install Ponytail, Unslop and Impeccable skills globally for all supported harnesses via skills.sh
  # shortcut: network install on every switch, when to upgrade: make it idempotent or run once
  home.activation.installAgentSkills = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    export PATH=${if isDarwin then "/opt/homebrew/bin" else lib.makeBinPath [ pkgs.nodejs pkgs.git ]}:$PATH
    run npx skills add DietrichGebert/ponytail -a claude-code codex cursor windsurf pi -g -y
    run npx skills add heydamir/unslop -a claude-code codex cursor windsurf pi -g -y
    run npx skills add pbakaus/impeccable -a claude-code codex cursor windsurf pi -g -y
  '';

  # Register RTK's output-compression hook in each harness. Claude uses --hook-only so rtk
  # doesn't append @RTK.md to the shared AGENTS.md; Codex needs its AGENTS.md reference, which
  # rtk skips if the file already has it. Windsurf has no hook API (rules file only), so it is
  # not covered. Re-running is idempotent. rtk is installed by Homebrew (configuration.nix).
  home.activation.installRtkHooks = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    export PATH=${if isDarwin then "/opt/homebrew/bin" else "${config.home.path}/bin"}:$PATH
    if command -v rtk >/dev/null; then
      run rtk init -g --agent claude --hook-only --auto-patch
      # Skipped on Linux: it writes a path with your username into the shared AGENTS.md,
      # which is a tracked file in this public repo.
      ${lib.optionalString isDarwin "run rtk init -g --codex"}
      run rtk init -g --agent cursor --auto-patch
      run rtk init -g --agent pi
    fi
  '';
}
