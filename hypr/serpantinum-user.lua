-- Values chosen in Serpantinum's settings window (Desktop / Gaming pages), Serpantinum session only.
-- Stored in ~/.config/serp-settings/hypr.ini by serp-settings; loaded after serpantinum-look.lua.
-- serp-settings re-runs this file through `hyprctl eval` to apply changes live (no reload).
-- Delete the ini (or this require in hyprland.lua) to go back to the shipped look.

local function read_ini()
  local f = io.open(os.getenv("HOME") .. "/.config/serp-settings/hypr.ini", "r")
  if not f then return {} end
  local v = {}
  for line in f:lines() do
    local k, raw = line:match("^%s*([%w_%.]+)%s*=%s*(.-)%s*$")
    if k and not line:match("^%s*#") then
      if raw == "true" then v[k] = true
      elseif raw == "false" then v[k] = false
      elseif tonumber(raw) then v[k] = tonumber(raw)
      else v[k] = raw end
    end
  end
  f:close()
  return v
end

local v = read_ini()
local cfg = {}
local function put(path, value)
  local t = cfg
  local parts = {}
  for p in path:gmatch("[^%.]+") do parts[#parts + 1] = p end
  for i = 1, #parts - 1 do
    t[parts[i]] = t[parts[i]] or {}
    t = t[parts[i]]
  end
  t[parts[#parts]] = value
end

for k, value in pairs(v) do
  local top = k:match("^(%w+)%.")
  if top == "general" or top == "decoration" or top == "input" or top == "misc" or top == "render"
     or top == "dwindle" or top == "master" or top == "scrolling" or top == "layout" then
    put(k, value)
  end
end
if v["motion.enabled"] ~= nil then put("animations.enabled", v["motion.enabled"]) end
if next(cfg) then hl.config(cfg) end

-- Tiling > Floating: every new window floats. One rule, kept in a global so re-running this file
-- (live apply) switches it on/off instead of stacking up copies.
if not _G.serpFloatAll then
  _G.serpFloatAll = hl.window_rule({ name = "serp-float-all", match = { class = ".*" }, float = true })
end
_G.serpFloatAll:set_enabled(v["tiling.float_all"] == true)

-- Motion: same curves as serpantinum-look.lua, speeds scaled (higher "speed" setting = faster).
if v["motion.speed"] or v["motion.window_style"] or v["motion.workspace_style"] then
  local k = tonumber(v["motion.speed"]) or 1.0
  if k < 0.25 then k = 0.25 end
  local function sp(base) return math.max(0.5, base / k) end
  local win = v["motion.window_style"] or "popin"
  local winIn = (win == "popin") and "popin 86%" or win
  local winOut = (win == "popin") and "popin 92%" or win
  local ws = v["motion.workspace_style"] or "slide"
  hl.animation({ leaf = "windowsIn",  enabled = true, speed = sp(4.0), bezier = "emphasized", style = winIn })
  hl.animation({ leaf = "windowsOut", enabled = true, speed = sp(2.6), bezier = "exit",       style = winOut })
  hl.animation({ leaf = "windowsMove", enabled = true, speed = sp(3.6), bezier = "standard" })
  hl.animation({ leaf = "fadeIn",     enabled = true, speed = sp(3.0), bezier = "soft" })
  hl.animation({ leaf = "fadeOut",    enabled = true, speed = sp(2.4), bezier = "soft" })
  hl.animation({ leaf = "layersIn",   enabled = true, speed = sp(3.2), bezier = "emphasized", style = "fade" })
  hl.animation({ leaf = "layersOut",  enabled = true, speed = sp(2.4), bezier = "exit",       style = "fade" })
  hl.animation({ leaf = "workspaces", enabled = true, speed = sp(4.2), bezier = "settle",     style = ws })
end

-- Cursor theme and size (also set live by serp-settings with `hyprctl setcursor`).
if v["cursor.theme"] and v["cursor.theme"] ~= "" then
  hl.env("XCURSOR_THEME", v["cursor.theme"])
  hl.env("HYPRCURSOR_THEME", v["cursor.theme"])
  hl.env("XCURSOR_SIZE", tostring(v["cursor.size"] or 24))
  hl.env("HYPRCURSOR_SIZE", tostring(v["cursor.size"] or 24))
end

-- Drop-down terminal (Settings > Desktop > Drop-down terminal). One key slides a terminal in from a hidden
-- workspace (special:dropterm) and out again; ~/.local/bin/serp-dropterm does the work.
-- Globals keep re-runs of this file (live apply) from stacking up copies of the key or the focus watcher.
do
  local keys = { super_grave = "SUPER + grave", f12 = "F12", super_t = "SUPER + T", super_z = "SUPER + Z" }
  if _G.serpDropBind then pcall(function() _G.serpDropBind:remove() end); _G.serpDropBind = nil end
  if _G.serpDropKey then pcall(hl.unbind, _G.serpDropKey); _G.serpDropKey = nil end
  if v["look.dropterm"] ~= false then
    local key = keys[v["look.dropterm_key"] or "super_grave"] or "SUPER + grave"
    _G.serpDropKey = key
    _G.serpDropBind = hl.bind(key, hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/serp-dropterm toggle"),
      { description = "Drop-down terminal" })
  end
  -- hide it when another window takes focus
  _G.serpDropAutohide = v["look.dropterm_autohide"] == true
  -- a click outside it has to reach the window underneath for focus to move there
  if v["look.dropterm_autohide"] ~= nil then hl.config({ input = { special_fallthrough = _G.serpDropAutohide } }) end
  if not _G.serpDropSub then
    _G.serpDropSub = hl.on("window.active", function(w)
      if not _G.serpDropAutohide or not w or w.class == "serp-dropterm" then return end
      local sp = hl.get_active_special_workspace()
      if sp and sp.name == "special:dropterm" then hl.dispatch(hl.dsp.workspace.toggle_special("dropterm")) end
    end)
  end
  -- how it comes in, and whether the rest of the screen darkens behind it
  if v["look.dropterm_motion"] then
    local m = v["look.dropterm_motion"]
    local style = (m == "fade") and "fade" or "slidevert"
    hl.animation({ leaf = "specialWorkspaceIn",  enabled = m ~= "off", speed = 3.6, bezier = "emphasized", style = style })
    hl.animation({ leaf = "specialWorkspaceOut", enabled = m ~= "off", speed = 2.8, bezier = "exit",       style = style })
  end
  if v["look.dropterm_dim"] ~= nil then
    hl.config({ decoration = { dim_special = (v["look.dropterm_dim"] == false) and 0.0 or 0.25 } })
  end
end

-- Frosted backdrop behind the Super menu (Settings > Launcher > Super menu > Blur behind it). serp-hub draws a
-- dim over the whole screen in its own layer; this blurs what's under it. One handle, switched on and off on re-runs.
do
  if not _G.serpHubBlur then
    _G.serpHubBlur = hl.layer_rule({ name = "serp-hub-blur", match = { namespace = "^serp-hub$" }, blur = true, ignore_alpha = 0.2 })
  end
  pcall(function() _G.serpHubBlur:set_enabled(v["look.hub_blur"] ~= false) end)
end

-- Deep focus (Super+O): a timed session in the island (shown or hidden) that turns on Do Not Disturb and
-- dims the windows you are not using, then puts both back. Length: look.island_deep_min (default 50).
do
  if _G.serpFocusBind then pcall(function() _G.serpFocusBind:remove() end); _G.serpFocusBind = nil end
  pcall(hl.unbind, "SUPER + O")
  if v["look.focus_key"] ~= false then
    _G.serpFocusBind = hl.bind("SUPER + O", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/serp-island deepToggle"),
      { description = "Deep focus session" })
  end
end

-- Alt+Tab window switcher (serp-hub's Switcher.qml): hold Alt, tap Tab, let go to switch.
-- The Alt-release bind covers a quick tap that ends before the switcher has the keyboard.
do
  for _, b in ipairs(_G.serpSwitchBinds or {}) do pcall(function() b:remove() end) end
  _G.serpSwitchBinds = {}
  pcall(hl.unbind, "ALT + Tab"); pcall(hl.unbind, "ALT + SHIFT + Tab"); pcall(hl.unbind, "ALT + ALT_L")
  if v["look.switcher"] ~= false then
    local q = "qs -c serp-hub ipc call switcher "
    table.insert(_G.serpSwitchBinds, hl.bind("ALT + Tab", hl.dsp.exec_cmd(q .. "next"), { description = "Switch windows" }))
    table.insert(_G.serpSwitchBinds, hl.bind("ALT + SHIFT + Tab", hl.dsp.exec_cmd(q .. "prev"), { description = "Switch windows (back)" }))
  end
end

-- Super menu (serp-hub): tap the Super key on its own; the display switcher is on Super + Alt + M.
do
  for _, b in ipairs(_G.serpHubBinds or {}) do pcall(function() b:remove() end) end
  _G.serpHubBinds = {}
  pcall(hl.unbind, "SUPER + SUPER_L"); pcall(hl.unbind, "SUPER + ALT + M")
  local hub = os.getenv("HOME") .. "/.local/bin/serp-hub "
  table.insert(_G.serpHubBinds, hl.bind("SUPER + SUPER_L", hl.dsp.exec_cmd(hub .. "toggle"), { release = true, description = "Super menu" }))
  table.insert(_G.serpHubBinds, hl.bind("SUPER + ALT + M", hl.dsp.exec_cmd(hub .. "display"), { description = "Display switcher" }))
end

-- Start the Super menu process (also runs Alt+Tab and the drop-down guard) and the border colour sync at login.
hl.on("hyprland.start", function()
  hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/serp-hub start")
  hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/serp-border-sync")
end)

-- Notification centre on Super + Shift + N.
do
  if _G.serpNotifBind then pcall(function() _G.serpNotifBind:remove() end); _G.serpNotifBind = nil end
  pcall(hl.unbind, "SUPER + SHIFT + N")
  _G.serpNotifBind = hl.bind("SUPER + SHIFT + N", hl.dsp.exec_cmd("serpantinum msg toggle notifications"), { description = "Notification centre" })
end
