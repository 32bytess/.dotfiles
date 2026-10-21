import QtQuick
import Quickshell

// network (leader), then bluetooth and NordVPN in the drawer.
Drawer {
	id: root

	property var net: ({ type: "", connection: "", device: "" })
	property bool btPowered: false
	property var btDevices: []
	property var vpn: ({})

	leader: BarIcon {
		icon: root.net.type === "wifi" ? "\u{f05a9}"
			: root.net.type === "ethernet" ? "\u{f0200}"
			: "\u{f05aa}"
		color: root.net.type === "" ? Theme.error : Theme.accent
		tooltip: root.net.type === "" ? "Disconnected" : root.net.connection + " (" + root.net.device + ")"
		onClicked: button => BarState.run(button === Qt.RightButton
			? "nmcli radio wifi $(nmcli radio wifi | grep -q enabled && echo off || echo on)"
			: "wifi-manager")
	}

	BarIcon {
		icon: !root.btPowered ? "\u{f00b2}" : root.btDevices.length > 0 ? "\u{f00b1}" : "\u{f00af}"
		color: root.btPowered && root.btDevices.length > 0 ? Theme.accent : Theme.muted
		tooltip: !root.btPowered ? "Bluetooth off"
			: root.btDevices.length + " connected" + (root.btDevices.length > 0 ? "\n\n" + root.btDevices.join("\n") : "")
		onClicked: button => {
			if (button === Qt.RightButton)
				BarState.run("bluetoothctl show | grep -q 'Powered: yes' && bluetoothctl power off || bluetoothctl power on");
			else
				BarState.run("blueman-manager");
			bluetooth.refresh();
		}
	}

	BarIcon {
		icon: root.vpn.text ?? ""
		visible: icon !== ""
		color: root.vpn.class === "connected" ? Theme.ok : Theme.muted
		tooltip: root.vpn.tooltip ?? ""
		onClicked: button => BarState.run("$HOME/.local/bin/nordvpn-waybar " + (button === Qt.RightButton ? "pick" : "toggle"))
	}

	Poll {
		command: ["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device"]
		interval: 5000
		onOutputChanged: {
			for (const line of output.split("\n")) {
				const f = line.split(":");
				if ((f[1] === "wifi" || f[1] === "ethernet") && f[2] === "connected") {
					root.net = { type: f[1], device: f[0], connection: f.slice(3).join(":").replace(/\\:/g, ":") };
					return;
				}
			}
			root.net = { type: "", connection: "", device: "" };
		}
	}

	Poll {
		id: bluetooth
		command: ["sh", "-c", "bluetoothctl show | grep -q 'Powered: yes' && echo on || echo off; bluetoothctl devices Connected"]
		interval: 10000
		onOutputChanged: {
			const lines = output.split("\n");
			root.btPowered = lines[0] === "on";
			root.btDevices = lines.slice(1)
				.filter(l => l.startsWith("Device "))
				.map(l => l.split(" ").slice(2).join(" "));
		}
	}

	Poll {
		id: vpnPoll
		command: ["sh", "-c", "command -v nordvpn >/dev/null && \"$HOME/.local/bin/nordvpn-waybar\" status"]
		interval: 10000
		onOutputChanged: {
			try {
				root.vpn = JSON.parse(output);
			} catch (e) {
				root.vpn = {};
			}
		}
	}

	// nordvpn-waybar calls `qs ipc call bar refresh vpn` after a change.
	Connections {
		target: BarState
		function onRefreshRequested(name) {
			if (name === "vpn")
				vpnPoll.refresh();
		}
	}
}
