local wezterm = require("wezterm")
local config = wezterm.config_builder()

config.color_scheme = "tokyonight_moon"
config.font = wezterm.font("Hack Nerd Font")
config.font_size = 13.0

config.window_decorations = "RESIZE"
config.window_padding = {
  left = 8,
  right = 8,
  top = 8,
  bottom = 8,
}

config.enable_tab_bar = true
config.hide_tab_bar_if_only_one_tab = true

-- dim panes that don't have focus
config.inactive_pane_hsb = {
  saturation = 0.8,
  brightness = 0.6,
}

config.scrollback_lines = 5000

-- Windows: open straight into Ubuntu (WSL2), and use Alt where macOS uses Cmd.
if wezterm.target_triple:find("windows") then
  config.default_domain = "WSL:Ubuntu"
  config.window_decorations = "TITLE | RESIZE" -- a title bar, so the window can be dragged
  config.font = wezterm.font_with_fallback({ "Hack Nerd Font", "JetBrains Mono" })
  config.warn_about_missing_glyphs = false

  local act = wezterm.action
  config.keys = {
    { key = "c", mods = "ALT", action = act.CopyTo("Clipboard") },
    { key = "v", mods = "ALT", action = act.PasteFrom("Clipboard") },
    { key = "t", mods = "ALT", action = act.SpawnTab("CurrentPaneDomain") },
    { key = "w", mods = "ALT", action = act.CloseCurrentTab({ confirm = true }) },
    { key = "n", mods = "ALT", action = act.SpawnWindow },
  }
end

return config
