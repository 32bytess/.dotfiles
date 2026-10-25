// Qt has no icon theme of its own here, so notification and tray icons
// looked up by name would fail without this.
//@ pragma IconTheme breeze-dark

// Hyprland shell. Per screen: a slim strip (clock, workspace dots, status
// glyphs) that grows into the full bar on hover, or stays open after
// `qs ipc call bar toggle` (Super+Shift+B) on the focused monitor. Plus the notification daemon: popups
// and a control center (`qs ipc call notifs toggle`, Super+N) on the focused
// monitor. Sway keeps waybar and swaync.
import QtQuick
import Quickshell

ShellRoot {
	Variants {
		model: Quickshell.screens

		Bar {}
	}

	NotificationPopups {}
	ControlCenter {}
}
