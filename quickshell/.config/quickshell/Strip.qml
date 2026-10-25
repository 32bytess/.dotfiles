import QtQuick
import Quickshell
import Quickshell.Hyprland

// The collapsed bar: hours over minutes on top, the workspace dots in the
// middle and, at the bottom, the glyphs of the open bar's `status` icons.
// Those are mirrored rather than rebuilt, so each module keeps its own icon
// and colour logic.
Item {
	id: root

	property HyprlandMonitor monitor
	property list<Item> status

	SystemClock {
		id: clock
		precision: SystemClock.Minutes
	}

	Column {
		anchors.top: parent.top
		anchors.topMargin: 8
		anchors.horizontalCenter: parent.horizontalCenter
		spacing: -3

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			text: Qt.formatDateTime(clock.date, "HH")
			font.family: Theme.font
			font.pixelSize: 11
			font.bold: true
			color: Theme.fg
		}

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			text: Qt.formatDateTime(clock.date, "mm")
			font.family: Theme.font
			font.pixelSize: 11
			color: Theme.accent
		}
	}

	WorkspaceDots {
		anchors.centerIn: parent
		monitor: root.monitor
	}

	Column {
		anchors.bottom: parent.bottom
		anchors.bottomMargin: 8
		anchors.horizontalCenter: parent.horizontalCenter
		spacing: 6

		Repeater {
			model: root.status

			Text {
				required property Item modelData

				anchors.horizontalCenter: parent.horizontalCenter
				visible: modelData.present
				text: modelData.icon
				font.family: Theme.font
				font.pixelSize: 12
				color: modelData.color

				Behavior on color { ColorAnimation { duration: 150 } }
			}
		}
	}
}
