-- ~/dotfiles/wezterm/wezterm.lua
-- Minimal: Nushell + clipboard + font/links + splits. Everything else is WezTerm default.
local wezterm = require("wezterm")
local act = wezterm.action
local config = wezterm.config_builder()

-- Bash remains the login shell; WezTerm opens Nushell by default.
config.default_prog = { "/usr/bin/nu" }

-- Font (restored from the previous config).
config.font = wezterm.font_with_fallback({ "JetBrainsMono Nerd Font Mono", "JetBrains Mono" })
config.font_size = 16

-- Color scheme (restored from the previous config).
config.color_scheme = "Catppuccin Mocha"

-- Ctrl+C: copy when there is a selection, otherwise interrupt.
-- Ctrl+V: paste.
local copy = act.CopyTo("Clipboard")
local paste = act.PasteFrom("Clipboard")

-- Ctrl+Tab: move to the next pane; after the last pane, move to the next tab.
-- Ctrl+Shift+Tab does the same in reverse.
local function pane_or_tab(direction)
  return wezterm.action_callback(function(window, pane)
    local tab = window:active_tab()
    local panes = tab:panes_with_info()
    local current = 0
    for _, info in ipairs(panes) do
      if info.is_active then
        current = info.index
        break
      end
    end
    for _, info in ipairs(panes) do
      if info.index == current + direction then
        info.pane:activate()
        return
      end
    end
    window:perform_action(act.ActivateTabRelative(direction), pane)
  end)
end

config.keys = {
  {
    key = "c",
    mods = "CTRL",
    action = wezterm.action_callback(function(window, pane)
      if window:get_selection_text_for_pane(pane) ~= "" then
        window:perform_action(copy, pane)
        window:perform_action(act.ClearSelection, pane)
      else
        window:perform_action(act.SendKey { key = "c", mods = "CTRL" }, pane)
      end
    end),
  },
  { key = "v", mods = "CTRL", action = paste },
  -- Ctrl+Backspace: delete the whole word before the cursor (sends Ctrl+W to the shell).
  { key = "Backspace", mods = "CTRL", action = act.SendString("\x17") },
  -- Splits: Ctrl+Alt+H = side-by-side (new pane right), Ctrl+Alt+V = stacked (new pane below).
  { key = "h", mods = "CTRL|ALT", action = act.SplitHorizontal { domain = "CurrentPaneDomain" } },
  { key = "v", mods = "CTRL|ALT", action = act.SplitVertical { domain = "CurrentPaneDomain" } },
  -- Pane-first cycling: Ctrl+Tab moves through panes, then to the next tab.
  { key = "Tab", mods = "CTRL", action = pane_or_tab(1) },
  { key = "Tab", mods = "CTRL|SHIFT", action = pane_or_tab(-1) },
  -- Tab switching when you don't want to go through panes.
  { key = "Tab", mods = "CTRL|ALT", action = act.ActivateTabRelative(1) },
  { key = "Tab", mods = "CTRL|ALT|SHIFT", action = act.ActivateTabRelative(-1) },
}

-- Ctrl+Click opens links.
config.mouse_bindings = {
  { event = { Up = { streak = 1, button = "Left" } }, mods = "CTRL", action = act.OpenLinkAtMouseCursor },
}

-- Window opacity from the shell:  wez-opacity [toggle|0.0-1.0]
-- The script saves the chosen value, then emits an OSC 1337 signal.
-- Reloading applies it to every window, including windows opened later.
local cache_dir = os.getenv("XDG_CACHE_HOME") or (wezterm.home_dir .. "/.cache")
local opacity_file = io.open(cache_dir .. "/wezterm-opacity", "r")
if opacity_file then
  local value = tonumber(opacity_file:read("*a"))
  opacity_file:close()
  if value then
    config.window_background_opacity = math.max(0.0, math.min(1.0, value))
  end
end

wezterm.on("user-var-changed", function(window, pane, name, value)
  if name == "wezterm_opacity" then
    wezterm.reload_configuration()
  end
end)

return config
