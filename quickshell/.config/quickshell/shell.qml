// Hyprland bar. One PanelWindow per screen: a slim strip of workspace dots
// that grows into the full bar on hover, or stays open after
// `qs ipc call bar toggle` (Super+Shift+B) on the focused monitor.
// Sway keeps waybar; see waybar/.config/waybar/sway/.
import QtQuick
import Quickshell

ShellRoot {
	Variants {
		model: Quickshell.screens

		Bar {}
	}
}
