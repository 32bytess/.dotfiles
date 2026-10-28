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
	-- Mic processing (easyeffects/ package): creates the "Easy Effects Source"
	-- that apps record from. Its XDG autostart entry never runs under Hyprland.
	hl.exec_cmd("easyeffects --service-mode")

	-- swayidle in the saved idle mode (normal: lock at 10 min, displays off at
	-- 15; nolock: displays off only; awake: never idle). Every mode locks
	-- before suspend. Switched from the control center's Idle tile.
	hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/idle-mode --restore")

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
