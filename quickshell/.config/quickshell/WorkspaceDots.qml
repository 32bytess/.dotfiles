import QtQuick
import Quickshell.Hyprland

// The collapsed strip: one dot per workspace on this monitor, the active one
// stretched into a pill.
Column {
	id: root

	property HyprlandMonitor monitor
	readonly property var workspaces: monitor === null ? [] : Hyprland.workspaces.values
		.filter(w => w.id > 0 && w.monitor !== null && w.monitor.name === monitor.name)
		.sort((a, b) => a.id - b.id)

	spacing: 6

	Repeater {
		model: root.workspaces

		Rectangle {
			required property HyprlandWorkspace modelData
			readonly property bool active: root.monitor !== null
				&& root.monitor.activeWorkspace !== null
				&& root.monitor.activeWorkspace.id === modelData.id

			anchors.horizontalCenter: parent.horizontalCenter
			width: 8
			height: active ? 24 : 8
			radius: 4
			color: modelData.urgent ? Theme.error : active ? Theme.accent : Theme.muted

			Behavior on height { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }
			Behavior on color { ColorAnimation { duration: 200 } }
		}
	}
}
