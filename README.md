# dotfiles

My personal Mac setup, managed with nix-darwin and home-manager.
One repo, one command, and this Mac ends up configured the same way every time.

Modeled on [kunchenguid/dotfiles](https://github.com/kunchenguid/dotfiles); see
[Deviations from the reference](#deviations-from-the-reference) for what's different and why.

## What you get

Running the switch builds:

- Homebrew apps: this machine's formulae, plus WezTerm, herdr, and the Pi coding agent
- Nix user packages (ripgrep, fd, fzf, jq, lazygit, Neovim, Hack Nerd Font)
- Coding agent setup: Ponytail, Unslop and Impeccable skills for Claude Code, Codex, Cursor, Windsurf, and Pi, plus OpenAI
  Codex, Claude, Grok, and OpenRouter models in Pi (see [Pi coding agent](#pi-coding-agent) below)
- Shell (zsh + oh-my-zsh, `robbyrussell` theme, `git` plugin, existing aliases)
- Editor (fresh Neovim config: lazy.nvim, treesitter, telescope, neo-tree, gitsigns, tokyonight)
- Terminal (WezTerm config, tokyonight color scheme, dimmed unfocused panes)
- `~/.gitconfig` and `~/.vimrc` carried over unchanged from this machine

## Prerequisites

- Apple Silicon Mac, by default.
- Intel Mac: change one line.
  In `configuration.nix`, set `nixpkgs.hostPlatform = "x86_64-darwin";` (the comment right there tells you the same thing).

## Fresh-machine setup

From a bare clone of this repo:

```sh
git clone <this-repo-url>
cd dotfiles
```

Before you run it: review "Make it yours" below, especially the Homebrew list and the
`home-manager.backupFileExtension` note if this machine already has real dotfiles on it.

```sh
./bootstrap.sh
```

`bootstrap.sh` does four things, in order:

1. Installs Determinate Nix, if it isn't already installed.
2. Symlinks this repo to `~/.dotfiles`.
   This has to happen before the first build, because `home.nix` points at config files through `~/.dotfiles`.
3. Checks the `user` configured in `flake.nix` against your actual macOS username, and offers to fix it for you if they differ.
4. Runs the first `darwin-rebuild switch`.
   It fetches the `darwin-rebuild` tool from the nix-darwin 26.05 release branch, then applies this repo's locked flake config.

After that, `darwin-rebuild` exists and you're on the normal workflow below.

### Validate without applying

Once Nix is installed (`bootstrap.sh` step 1 handles that), you can check that the config builds without touching your system:

```sh
nix flake check --no-build
nix build .#darwinConfigurations.mac.system --dry-run
```

## Windows 10 (Ubuntu on WSL2)

Windows stays as it is; the setup runs in Ubuntu inside it. You need version 2004 (build 19041) or later
and virtualization enabled in the BIOS.

1. In a normal PowerShell window (**not** as Administrator; Windows asks for permission when needed):

   ```powershell
   iwr -UseBasicParsing https://raw.githubusercontent.com/noppanit/dotfiles/main/windows/setup.ps1 -OutFile $env:TEMP\setup.ps1
   powershell -ExecutionPolicy Bypass -File $env:TEMP\setup.ps1
   ```

   The first run sets up Git on Windows and installs Ubuntu. Reboot, create your Ubuntu user, and run the
   second line again. That run installs Hack Nerd Font, WezTerm (opening into Ubuntu), a native Claude Code
   and a "Keep Ubuntu awake" desktop icon.

2. In WezTerm:

   ```sh
   git clone https://github.com/noppanit/dotfiles ~/code/dotfiles
   cd ~/code/dotfiles
   ./bootstrap.sh
   ```

   It asks for your **Ubuntu** password (for `sudo`), which is separate from the Windows one. If you never
   set one or forgot it, set a new one from a normal PowerShell window, then run `./bootstrap.sh` again:

   ```powershell
   wsl -d Ubuntu -u root passwd <ubuntu-user>
   ```

   If it asks you to restart WSL to turn on systemd, run `wsl --shutdown` in PowerShell and run it again.
   It ends by asking you to sign in to Tailscale.

### Git on Windows itself

`setup.ps1` also installs Git and the GitHub CLI on Windows, for use from PowerShell. Sign in once, in a
new PowerShell window:

```powershell
gh auth login
```

For Git alone, without Ubuntu, or to pick up changed settings later:

```powershell
iwr -UseBasicParsing https://raw.githubusercontent.com/noppanit/dotfiles/main/windows/git.ps1 -OutFile $env:TEMP\git.ps1
powershell -ExecutionPolicy Bypass -File $env:TEMP\git.ps1
```

Your Windows `.gitconfig` stays yours: it only gains an include of `home/.gitconfig` plus the few Windows
differences in `windows/gitconfig` (editor, line endings, long paths, file name case). Ubuntu has its own
Git and its own GitHub sign-in.

### Using it

In Ubuntu, `./rebuild.sh`, the shell aliases, `claude`, `codex`, `pi` and `herdr` work as on the Mac, plus
`pbcopy`, `pbpaste` and `open`. In WezTerm, Alt takes the place of Cmd (copy, paste, new tab, close tab,
new window).

From another machine on your tailnet, with the PC on and Ubuntu running (double-click "Keep Ubuntu
awake"): `herdr --remote ssh://<ubuntu-user>@<pc-name>`.

Differences from the Mac: RTK is not registered for Codex, and nothing here installs the Mac-only or
desktop apps (Ollama, Blender, OpenWhispr, JupyterLab).

## Daily use

Edit the config files in place, then apply:

```sh
./rebuild.sh
```

## Make it yours

- **Username**: `./bootstrap.sh` detects your macOS username and offers to set it, or change the single
  `user = "toy"` line in `flake.nix` yourself.
- **Host label** `"mac"`, in three places: `flake.nix` (the `darwinConfigurations."mac"` name),
  `rebuild.sh` (the `#mac` at the end of the flake reference), and `bootstrap.sh`'s first-switch command
  (also `#mac`). All three have to match.
- **CPU architecture**: `hostPlatform` in `configuration.nix` (see Prerequisites above).

**Homebrew cleanup:** this config does *not* set `homebrew.onActivation.cleanup`, so switching never
removes anything from Homebrew that isn't declared in `configuration.nix`'s `brews`/`casks` lists — it
only adds. If you want unlisted packages actively removed on every switch, add
`onActivation.cleanup = "zap";` under `homebrew` in `configuration.nix`, but first make sure every
package you want to keep is actually listed there.

## Repo tour

- `flake.nix` - the entry point. Wires up nixpkgs, nix-darwin, home-manager, and nix-homebrew, and
  declares the `mac` machine.
- `configuration.nix` - system-level config: Homebrew brews/casks. (No `system.defaults` - see
  Deviations below.)
- `home.nix` - user-level config: shell, packages, and the symlinks described below.
- `rebuild.sh` - re-applies the config after the first switch. Run this every time you make a change.
- `.githooks/pre-commit` - blocks commits that contain secrets. `bootstrap.sh` and `rebuild.sh` turn it on.
- `.github/workflows/check.yml` - evaluates the flake and smoke-tests the setup guards on pull requests.
- `wsl.nix`, `wsl/bootstrap.sh`, `windows/` - the Ubuntu-on-Windows setup (see above).
- `home/` - the actual config files that get symlinked into place.
- `AGENTS.md` - rules for coding agents working in this repo: check for secrets, then PR and merge.
  `CLAUDE.md` imports it.

## How the symlinks work

The files under `home/` are the real files - editing them here is editing your live config, no rebuild
needed to see the change in your editor. `home.nix` uses `mkOutOfStoreSymlink` to point paths like
`~/.config/nvim` straight at `home/.config/nvim` in this repo, so the two never drift out of sync.
You only run `./rebuild.sh` when you change something that isn't just a symlinked file, like the package
list.

`~/.zshrc` is generated by home-manager from `programs.zsh` in `home.nix` rather than symlinked, so edit
the shell config there, not as a standalone file.

## Deviations from the reference

This repo is modeled on [kunchenguid/dotfiles](https://github.com/kunchenguid/dotfiles) but deliberately
differs from it in a few places, because this was built to migrate an already-configured machine rather
than set up a fresh opinionated one:

1. **No `homebrew.onActivation.cleanup = "zap"`.** The reference removes any unlisted brew
   package/cask on every switch. Since this migrated a machine with real existing state, that's left
   off by default - see "Make it yours" above for how to turn it on later.
2. **No `system.defaults` block.** The reference forces its author's personal macOS UI prefs (dark
   mode, auto-hidden menu bar, Finder view style, etc.). This repo leaves current system UI behavior
   alone; add entries here if you want Nix to manage them.
3. **`home-manager.backupFileExtension = "hm-backup"`** is set in `flake.nix`. The reference doesn't
   need this because it targets fresh machines. This machine already had a plain `~/.zshrc`,
   `~/.gitconfig` and `~/.vimrc`; without this setting the first switch fails instead
   of adopting them. With it, home-manager renames each pre-existing file to `<name>.hm-backup` before
   symlinking its own.
4. **No opinionated `~/.config/herdr` content beyond keybindings.** The reference ships a personal
   theme/extension for `herdr` - that's the original author's own audited choice, not something to
   carry over blind. `herdr` is installed here with just a small `home/.config/herdr/config.toml` for
   its Ctrl+B prefix and pane keybindings, left otherwise at its defaults.
   `~/.pi/agent/settings.json` and `~/.pi/agent/extensions/` for the Pi coding agent *are* managed
   here - see [Pi coding agent](#pi-coding-agent) below. Everything else under `~/.pi/agent/` (auth
   tokens, the cached model catalog, and project trust decisions) is still left alone: those are either
   secrets or pure machine/session state that don't belong in a git repo.
5. **No Claude/Codex/opencode `AGENTS.md` symlinks, no `~/.claude/settings.json` management.** Out of
   scope for this repo; those are managed separately.
6. **Neovim config is authored fresh** for this repo (lazy.nvim, treesitter, telescope, neo-tree,
   gitsigns, tokyonight) rather than copied from the reference.

## Pi coding agent

`home/.pi/agent/settings.json` is symlinked to `~/.pi/agent/settings.json` the same way the dotfiles
above are - edit it here, `./rebuild.sh` isn't needed for changes to take effect (Pi reads it fresh each
launch). It configures model selection and automatic fallback:

- `home.nix` installs [Ponytail](https://github.com/DietrichGebert/ponytail),
  [Unslop](https://github.com/heydamir/unslop) and
  [Impeccable](https://github.com/pbakaus/impeccable) globally through skills.sh for Claude Code, Codex, Cursor, Windsurf, and Pi on every `./rebuild.sh`. An installation
  failure stops the switch instead of leaving the skills silently missing.
- `home/.agents/AGENTS.md` is the shared global instruction file, symlinked to `~/.claude/CLAUDE.md`,
  `~/.codex/AGENTS.md`, `~/.pi/agent/AGENTS.md` and Windsurf's `global_rules.md`. It tells every agent to
  use `unslop` for design work. Cursor keeps user rules in its settings UI, so paste it there by hand.
- `packages` also installs [`@cad0p/pi-fallback-provider`](https://github.com/cad0p/pi-fallback-provider),
  a third-party Pi extension: when the agent ends a turn with an error (quota, rate limit, etc.) and stays
  quiet for 20s - long enough for Pi's own same-provider retry to give up first - it automatically cycles
  to the next model in `enabledModels` and sends `continue` so the agent picks up where it left off. No
  extra config needed; it walks the `enabledModels` list below in order. Manual commands: `/cycle-model`
  to force a switch, `/fallback-refresh` to resync. Pi installs missing packages on next launch;
  if it doesn't, run `pi install npm:@cad0p/pi-fallback-provider` once.
  It's a small, single-maintainer package (MIT, ~3 GitHub stars at time of writing) - I read through its
  source before adding it, but Pi extensions run with full system access, same as any other npm package
  you'd install, so it's worth knowing that going in.
- `enabledModels` scopes `Ctrl+P` model cycling and sets the fallback order above (matched by glob, so
  it survives model-ID bumps in Pi's catalog):
  - GPT, Claude Sonnet/Opus/Fable, and Grok models by name
  - the newest open-weight OpenRouter models from Qwen, Kimi, DeepSeek, GLM and other makers, listed by
    exact ID, so add new releases by hand

  `extensions/openrouter-open-weights.ts` limits OpenRouter to open-weight models.

  OpenRouter bills for usage, and the fallback extension can switch to it automatically. Its entries are
  listed last so the other matches are tried first.
- `retry.provider.maxRetries` is pinned to `0` so a provider/SDK-level retry never silently absorbs a
  quota/rate-limit error before the fallback extension (or you) gets a chance to react to it. Pi's own
  agent-level retry (`retry.enabled`) still backs off and retries transient errors automatically first.
- `warnings.anthropicExtraUsage` stays on, since Claude access here goes through Pro/Max subscription
  auth billed as pay-per-token "extra usage", not a plan-limit allowance.

**What this does *not* do:** there's still no separate "planning" model/role - Pi has no built-in
concept of one. Pi ships a `plan-mode/` / `preset.ts` example (per-mode model + tool presets) under
`examples/extensions/` in the [Pi repo](https://github.com/earendil-works/pi) if you want to build that
later; for now, switch to Claude Opus by hand with `Ctrl+P` when you want it for planning. A web-search
tool is likewise left for you to add.

**One-time manual setup**, after `./rebuild.sh` applies the settings file (OAuth logins can't be
scripted, so this part isn't automatic):

1. Launch `pi`. It should install `@cad0p/pi-fallback-provider` on first run because it is declared
   in settings; `pi list` confirms. Ponytail is already installed globally by `./rebuild.sh`.
2. `/login` → **ChatGPT Plus/Pro (Codex)** → sign in. This is the default build model.
3. `/login` → **Claude Pro/Max** → sign in. Pi supports Anthropic subscription auth directly (billed as
   extra usage past your plan's included limits) - no separate Anthropic API key needed.
4. `/login xai` → **Use a subscription** (or an `XAI_API_KEY`) if you want Grok in the mix too.
5. `/login openrouter` → enter an OpenRouter API key, for the OpenRouter entries in `enabledModels`.
6. `/model`, pick the Codex model, press `Ctrl+S` to persist it as the startup default (this writes
   `defaultProvider`/`defaultModel` into the same settings file with whatever the live catalog's exact
   model ID is - deliberately not hand-typed here, since Pi's model IDs shift over time).
6. From here, quota errors on Codex should auto-fall-back to Claude Opus/Grok on their own. Use
   `Ctrl+P` to switch by hand any time, including to Opus for planning.

## Blender MCP

On the Mac, `./rebuild.sh` installs the official [Blender MCP server](https://www.blender.org/lab/mcp-server/)
with `uv` and registers it with Claude Code as `blender`. It needs Blender 5.1 or later.

The same rebuild installs the matching Blender add-on (v1.0.3, from a sha256-checked zip) and enables
it. It starts its server automatically and listens on port 9876.

**What is left by hand:** restart Blender if it was already open, and restart Claude Code so it loads
the new `blender` tools. Run `claude mcp list` to check the connection.

The server lets an agent run Python inside Blender with your user's access. Save your work first, and
only use it with prompts and files you trust.

To upgrade, change the commit in `home.nix` after reading what changed.

## Notes

The first time you launch `nvim`, it bootstraps [lazy.nvim](https://github.com/folke/lazy.nvim) by
cloning plugins from GitHub. That needs network access once; after that it's offline.

## License

See `LICENSE`.
