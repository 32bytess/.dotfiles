import QtQuick
import Quickshell.Hyprland

// Active keyboard layout, re-read on Hyprland's activelayout event.
BarIcon {
	id: root

	size: 12
	tooltip: ""

	function update(json) {
		let devices;
		try {
			devices = JSON.parse(json);
		} catch (e) {
			return;
		}
		const kb = devices.keyboards.find(k => k.main) ?? devices.keyboards[0];
		if (!kb)
			return;
		const layouts = kb.layout.split(",");
		const i = kb.active_layout_index ?? 0;
		icon = (layouts[i] ?? layouts[0]).trim();
		tooltip = kb.active_keymap;
	}

	Poll {
		id: devices
		command: ["hyprctl", "devices", "-j"]
		onOutputChanged: root.update(output)
	}

	Connections {
		target: Hyprland
		function onRawEvent(event) {
			if (event.name === "activelayout")
				devices.refresh();
		}
	}

	onClicked: BarState.run("hyprctl switchxkblayout current next")
}
