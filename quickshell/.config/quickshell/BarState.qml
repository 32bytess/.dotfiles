pragma Singleton

// State shared by every screen's bar, and the IPC entry points:
//   qs ipc call bar refresh vpn    re-poll a module now (nordvpn-waybar)
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Singleton {
	id: root

	// Workspace labels for the bar; anything not listed
	// falls back to the workspace name.
	readonly property var workspaceIcons: ({ "1": ">_" })

	function workspaceLabel(ws) {
		return workspaceIcons[ws.name] ?? ws.name;
	}

	signal refreshRequested(string name)

	function run(cmd) {
		Quickshell.execDetached(["sh", "-c", cmd]);
	}

	// Hyprland.dispatch() sends `dispatch <arg>`, which the Lua config parser
	// evaluates, so the argument must be an hl.dsp expression; the legacy
	// `workspace N` form is a syntax error (see CLAUDE.md).
	function focusWorkspace(target) {
		const ws = typeof target === "number" ? target : JSON.stringify(target);
		Hyprland.dispatch("hl.dsp.focus({ workspace = " + ws + " })");
	}

	IpcHandler {
		target: "bar"

		function refresh(name: string): void {
			root.refreshRequested(name);
		}
	}
}
