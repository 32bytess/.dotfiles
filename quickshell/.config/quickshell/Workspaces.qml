import QtQuick
import Quickshell.Hyprland

// Workspace buttons for one monitor. Clicks and scrolling go through
// BarState.focusWorkspace (Lua dispatch), never the legacy dispatcher.
Column {
	id: root

	property HyprlandMonitor monitor
	readonly property var workspaces: monitor === null ? [] : Hyprland.workspaces.values
		.filter(w => w.id > 0 && w.monitor !== null && w.monitor.name === monitor.name)
		.sort((a, b) => a.id - b.id)

	// Anything not listed falls back to the workspace name.
	readonly property var icons: ({ "1": ">_" })

	spacing: 4

	Repeater {
		model: root.workspaces

		Rectangle {
			id: button

			required property HyprlandWorkspace modelData
			readonly property bool active: root.monitor !== null
				&& root.monitor.activeWorkspace !== null
				&& root.monitor.activeWorkspace.id === modelData.id

			anchors.horizontalCenter: parent.horizontalCenter
			width: 30
			height: active ? 40 : 26
			radius: 10
			color: modelData.urgent ? Theme.error
				: active ? Theme.accent
				: mouse.containsMouse ? Qt.alpha(Theme.fg, 0.08)
				: "transparent"

			Behavior on height { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }
			Behavior on color { ColorAnimation { duration: 180 } }

			Text {
				anchors.centerIn: parent
				text: root.icons[button.modelData.name] ?? button.modelData.name
				font.family: Theme.font
				font.pixelSize: 12
				font.bold: button.active
				color: button.active || button.modelData.urgent ? Theme.bg
					: mouse.containsMouse ? Theme.fg : Theme.muted
			}

			MouseArea {
				id: mouse
				anchors.fill: parent
				hoverEnabled: true
				cursorShape: Qt.PointingHandCursor
				onClicked: BarState.focusWorkspace(button.modelData.id)
			}
		}
	}

	WheelHandler {
		onWheel: event => BarState.focusWorkspace(event.angleDelta.y > 0 ? "e-1" : "e+1")
	}
}
