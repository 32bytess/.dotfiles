-- Keep only your personal keybinding overrides here. Add new bindings with
-- o.bind or replace defaults with o.rebind.

local mod = "SUPER"

-- See current bindings and descriptions:
--   omarchy menu keybindings --print

-- To disable every Omarchy default binding, set this in
-- ~/.config/hypr/hyprland.lua before require("default.hypr.omarchy"), then add
-- only the bindings you want below:
--   omarchy_default_bindings = false

-- To disable all preinstalled app/webapp bindings, set:
--   omarchy_preinstalled_bindings = false

-- Add a new binding.
-- o.bind("SUPER + SHIFT + R", "SSH", "alacritty -e ssh your-server")

-- Change an existing binding. o.rebind takes the same arguments as o.bind.
-- This example replaces the default file manager with Flea.
-- o.rebind("SUPER + SHIFT + F", "File manager", { launch = "flea" })

-- Disable a default binding without replacing it.
-- hl.unbind("SUPER + SHIFT + B")

hl.unbind("SUPER + SHIFT + S")
-- Logitech MX Keys examples:
-- o.bind("SUPER + H", nil, "voxtype record toggle")
-- o.bind("SUPER + PERIOD", nil, { panel = "omarchy.emojis" })

-- Vim-style window navigation (SUPER + H/J/K/L) and swapping (SUPER + SHIFT + H/J/K/L).
-- Arrow keys (SUPER + arrows and SUPER + SHIFT + arrows) remain bound by Omarchy defaults.
o.bind(mod .. " + H", "Focus on left window", hl.dsp.focus({ direction = "l" }))
-- Replace SUPER + J (was: Toggle window split, moved to SUPER + E).
o.rebind(mod .. " + J", "Focus on below window", hl.dsp.focus({ direction = "d" }))
-- Replace SUPER + K (was: Keybindings, moved to SUPER + B).
o.rebind(mod .. " + K", "Focus on above window", hl.dsp.focus({ direction = "u" }))
-- Replace SUPER + L (was: Cycle workspace layout, moved to SUPER + W).
o.rebind(mod .. " + L", "Focus on right window", hl.dsp.focus({ direction = "r" }))

o.bind(mod .. " + SHIFT + H", "Swap window to the left", hl.dsp.window.swap({ direction = "l" }))
o.bind(mod .. " + SHIFT + J", "Swap window down", hl.dsp.window.swap({ direction = "d" }))
o.bind(mod .. " + SHIFT + K", "Swap window up", hl.dsp.window.swap({ direction = "u" }))
o.bind(mod .. " + SHIFT + L", "Swap window to the right", hl.dsp.window.swap({ direction = "r" }))

-- Relocated Omarchy defaults from SUPER + J/K/L:
o.bind(mod .. " + E", "Toggle window split", hl.dsp.layout("togglesplit"))
o.bind(mod .. " + B", "Keybindings", "omarchy-menu-keybindings")
-- Replace SUPER + W (was: close window, kept on SUPER + Q) with cycle workspace layout.
o.rebind(mod .. " + W", "Cycle workspace layout", "omarchy-hyprland-workspace-layout-toggle")

o.rebind(mod .. " + G", "Open Gemini WebApp", ' omarchy-launch-webapp "https://gemini.google.com" ')

-- Restore Right Alt as normal Alt by moving Omarchy's default push-to-talk
-- dictation binding from ALT + Alt_R to F9.
if o.dictation_installed() then
	hl.unbind("ALT + Alt_R")
	o.bind_hold(
		"F9",
		"Start dictation (push-to-talk)",
		"omarchy-dictation start",
		"Stop dictation (push-to-talk)",
		"omarchy-dictation stop"
	)
end
