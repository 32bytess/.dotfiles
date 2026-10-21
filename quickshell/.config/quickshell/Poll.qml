import QtQuick
import Quickshell.Io

// Runs `command` now and every `interval` ms (0: only on refresh()), keeping
// its trimmed stdout in `output`.
Item {
	id: root

	required property var command
	property int interval: 0
	property string output

	function refresh() {
		proc.running = true;
	}

	Process {
		id: proc
		command: root.command
		running: true
		stdout: StdioCollector {
			id: collector
			onStreamFinished: root.output = collector.text.trim()
		}
	}

	Timer {
		interval: root.interval
		running: root.interval > 0
		repeat: true
		onTriggered: root.refresh()
	}
}
