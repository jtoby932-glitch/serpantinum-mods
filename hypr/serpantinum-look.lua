-- Look for the Serpantinum session only (loaded by hyprland.lua after config/settings).
-- Caelestia has its own caelestia-look.lua; config/settings.lua stays the shared base.
--
-- Border colours follow Serpantinum's live palette (~/.local/state/serpantinum/qs_colors.json,
-- rewritten by matugen/AutoPalette on every wallpaper change). This file reads it on every config
-- load/reload; ~/.local/bin/serp-border-sync (started from autostart.lua) re-applies it live.

local function palette()
  local f = io.open(os.getenv("HOME") .. "/.local/state/serpantinum/qs_colors.json", "r")
  if not f then return {} end
  local text = f:read("a")
  f:close()
  local c = {}
  for key, hex in text:gmatch('"([%w_]+)"%s*:%s*"#(%x%x%x%x%x%x)"') do c[key] = hex:lower() end
  return c
end

local c = palette()
local accent = c.blue or "adc6ff"       -- Serpantinum's primary (ThemeBackend: primary = blue)
local quiet  = c.surface2 or "33353a"

hl.config({
  general = {
    border_size = 1,
    col = {
      active_border   = "rgba(" .. accent .. "cc)",
      inactive_border = "rgba(" .. quiet .. "55)",
    },
  },
  decoration = {
    shadow = {
      enabled = true,
      range = 18,
      render_power = 3,
      offset = "0 4",
      color = "rgba(0000005c)",
      color_inactive = "rgba(00000030)",
    },
  },
})

-- Motion: one curve per intent instead of one overshoot curve for everything.
hl.curve("emphasized", { type = "bezier", points = { {0.05, 0.7}, {0.1, 1.0} } })   -- things arriving
hl.curve("exit",       { type = "bezier", points = { {0.3, 0.0}, {0.8, 0.15} } })   -- things leaving
hl.curve("standard",   { type = "bezier", points = { {0.2, 0.0}, {0.0, 1.0} } })    -- moves and resizes
hl.curve("soft",       { type = "bezier", points = { {0.25, 0.1}, {0.25, 1.0} } })  -- fades
hl.curve("settle",     { type = "bezier", points = { {0.34, 1.2}, {0.64, 1.0} } })  -- a little give, for workspaces

hl.animation({ leaf = "windowsIn",           enabled = true, speed = 4.0, bezier = "emphasized", style = "popin 86%" })
hl.animation({ leaf = "windowsOut",          enabled = true, speed = 2.6, bezier = "exit",       style = "popin 92%" })
hl.animation({ leaf = "windowsMove",         enabled = true, speed = 3.6, bezier = "standard" })
hl.animation({ leaf = "fadeIn",              enabled = true, speed = 3.0, bezier = "soft" })
hl.animation({ leaf = "fadeOut",             enabled = true, speed = 2.4, bezier = "soft" })
hl.animation({ leaf = "fadeSwitch",          enabled = true, speed = 3.0, bezier = "soft" })
hl.animation({ leaf = "fadeShadow",          enabled = true, speed = 3.0, bezier = "soft" })
hl.animation({ leaf = "fadeDim",             enabled = true, speed = 3.0, bezier = "soft" })
hl.animation({ leaf = "border",              enabled = true, speed = 4.0, bezier = "soft" })
hl.animation({ leaf = "layersIn",            enabled = true, speed = 3.2, bezier = "emphasized", style = "fade" })
hl.animation({ leaf = "layersOut",           enabled = true, speed = 2.4, bezier = "exit",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",        enabled = true, speed = 3.0, bezier = "soft" })
hl.animation({ leaf = "fadeLayersOut",       enabled = true, speed = 2.2, bezier = "soft" })
hl.animation({ leaf = "workspaces",          enabled = true, speed = 4.2, bezier = "settle",     style = "slide" })
hl.animation({ leaf = "specialWorkspaceIn",  enabled = true, speed = 3.6, bezier = "emphasized", style = "slidevert" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 2.8, bezier = "exit",       style = "slidevert" })

-- Apps may not maximize themselves (kitty remembers "maximized" from its last window and asks for it
-- on every launch, covering the other tiles until moved). Super+Alt+F still maximizes on purpose.
hl.window_rule({
  name = "suppress-maximize-events",
  match = { class = ".*" },
  suppress_event = "maximize",
})
