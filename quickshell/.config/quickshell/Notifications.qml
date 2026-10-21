import QtQuick
import Quickshell.Io

// swaync's state, streamed by `swaync-client -swb` (one JSON line per change).
BarIcon {
	id: root

	property string state: "none"

	icon: state.startsWith("dnd") ? "\u{f009b}" : "\u{f009a}"
	color: state.startsWith("dnd") ? Theme.muted
		: state === "notification" || state === "inhibited-notification" ? Theme.warning
		: Theme.accent
	tooltip: ""

	onClicked: button => BarState.run(button === Qt.RightButton ? "swaync-client -d -sw" : "swaync-client -t -sw")

	Process {
		id: proc
		command: ["swaync-client", "-swb"]
		running: true
		stdout: SplitParser {
			onRead: line => {
				try {
					root.state = JSON.parse(line).alt;
				} catch (e) {}
			}
		}
		// swaync may not be up yet at login, or may restart.
		onExited: restart.start()
	}

	Timer {
		id: restart
		interval: 2000
		onTriggered: proc.running = true
	}
}
