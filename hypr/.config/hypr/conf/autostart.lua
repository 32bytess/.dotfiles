local hw = require("conf.hardware")

-- Distros disagree on where non-PATH helpers live (/usr/libexec on Fedora and
-- Debian, /usr/lib on Arch), and some of these are simply not installed
-- everywhere. Build a shell snippet that runs the first candidate that exists
-- and stays quiet when none does, instead of hardcoding one distro's layout.
local function try_exec(candidates, args)
	local list = {}
	for _, path in ipairs(candidates) do
		list[#list + 1] = '"' .. path .. '"'
	end
	return "for p in "
		.. table.concat(list, " ")
		.. '; do if [ -x "$p" ]; then "$p" '
		.. (args or "")
		.. " & break; fi; done"
end

local XDG_PORTAL = {
	"/usr/libexec/xdg-desktop-portal",
	"/usr/lib/xdg-desktop-portal",
	"/usr/lib64/xdg-desktop-portal",
}

local POLKIT_AGENT = {
	"/usr/libexec/kf6/polkit-kde-authentication-agent-1",
	"/usr/lib/kf6/polkit-kde-authentication-agent-1",
	"/usr/lib/polkit-kde-authentication-agent-1",
	"/usr/libexec/polkit-gnome-authentication-agent-1",
	"/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1",
	"/usr/bin/lxpolkit",
}

hl.on("hyprland.start", function()
	-- Export the session env to dbus & systemd, then bring up the screen-share
	-- portal stack. Done in one ordered sh -c so the portal sees WAYLAND_DISPLAY /
	-- XDG_CURRENT_DESKTOP / HYPRLAND_INSTANCE_SIGNATURE before it starts.
	-- The frontend is launched directly (--replace) because the systemd unit has
	-- Requisite=graphical-session.target, which this session never activates.
	hl.exec_cmd(
		"sh -c '"
			.. "dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP=Hyprland HYPRLAND_INSTANCE_SIGNATURE; "
			.. "systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE; "
			.. "systemctl --user stop xdg-desktop-portal xdg-desktop-portal-hyprland xdg-desktop-portal-gtk; "
			.. "systemctl --user start xdg-desktop-portal-hyprland xdg-desktop-portal-gtk; "
			.. try_exec(XDG_PORTAL, "--replace")
			.. "'"
	)

	-- The bar is Quickshell (quickshell/ package); waybar only until it is
	-- installed.
	hl.exec_cmd("sh -c 'command -v qs >/dev/null && exec qs || exec \"$HOME/.local/bin/waybar\"'")
	hl.exec_cmd("sh -c '" .. try_exec(POLKIT_AGENT) .. "'")
	hl.exec_cmd("kwalletd6")
	-- Quickshell is also the notification daemon; swaync only without it.
	hl.exec_cmd("sh -c 'command -v qs >/dev/null || exec swaync'")
	-- Daemon behind `wifi-manager --toggle` (keybind) and the waybar network
	-- click; without it running, both signal nothing.
	hl.exec_cmd("wifi-manager")

	-- Lock after 10 min idle, blank the displays after 15, and always lock
	-- before suspend. DPMS goes through the Lua dispatcher: legacy
	-- `hyprctl dispatch dpms off` is a syntax error under the Lua config.
	hl.exec_cmd(
		"swayidle -w "
			.. "timeout 600 'swaylock -f' "
			.. [[timeout 900 "hyprctl dispatch 'hl.dsp.dpms({ action = \"off\" })'" ]]
			.. [[resume "hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'" ]]
			.. "before-sleep 'swaylock -f'"
	)

	-- Tray apps register as StatusNotifierItems with the StatusNotifierWatcher,
	-- which the bar itself owns. Launching them before the bar has claimed the
	-- bus name loses the race and the icons never appear (nm-applet falls back
	-- to legacy XEmbed, invisible on Wayland). Wait for the watcher first.
	hl.exec_cmd(
		"sh -c '"
			.. "for i in $(seq 1 100); do "
			.. "busctl --user list --no-legend 2>/dev/null | grep -q org.kde.StatusNotifierWatcher && break; "
			.. "sleep 0.1; done; "
			.. "nm-applet --indicator & "
			.. "blueman-applet &"
			.. "'"
	)
	hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/wallpaper-picker --restore")
end)
