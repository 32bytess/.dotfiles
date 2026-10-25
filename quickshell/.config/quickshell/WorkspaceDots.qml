import QtQuick
import Quickshell.Hyprland

// The collapsed strip's workspaces: one small pill per workspace on this
// monitor, labelled like the open bar's buttons, the active one filled with
// the accent and stretched taller.
Column {
	id: root

	property HyprlandMonitor monitor
	readonly property var workspaces: monitor === null ? [] : Hyprland.workspaces.values
		.filter(w => w.id > 0 && w.monitor !== null && w.monitor.name === monitor.name)
		.sort((a, b) => a.id - b.id)

	spacing: 4

	Repeater {
		model: root.workspaces

		Rectangle {
			id: dot

			required property HyprlandWorkspace modelData
			readonly property bool active: root.monitor !== null
				&& root.monitor.activeWorkspace !== null
				&& root.monitor.activeWorkspace.id === modelData.id

			anchors.horizontalCenter: parent.horizontalCenter
			width: 16
			height: active ? 26 : 16
			radius: 6
			color: modelData.urgent ? Theme.error : active ? Theme.accent : "transparent"

			Behavior on height { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }
			Behavior on color { ColorAnimation { duration: 200 } }

			Text {
				anchors.centerIn: parent
				text: BarState.workspaceLabel(dot.modelData)
				font.family: Theme.font
				font.pixelSize: 9
				font.bold: dot.active
				color: dot.active || dot.modelData.urgent ? Theme.bg : Theme.muted

				Behavior on color { ColorAnimation { duration: 200 } }
			}
		}
	}
}
