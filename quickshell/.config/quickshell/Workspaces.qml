import QtQuick
import Quickshell.Hyprland

// Workspace buttons for one monitor, with an accent pill that slides to the
// active one. Clicks and scrolling go through BarState.focusWorkspace (Lua
// dispatch), never the legacy dispatcher.
Item {
	id: root

	property HyprlandMonitor monitor
	readonly property var workspaces: monitor === null ? [] : Hyprland.workspaces.values
		.filter(w => w.id > 0 && w.monitor !== null && w.monitor.name === monitor.name)
		.sort((a, b) => a.id - b.id)
	readonly property int activeIndex: monitor === null || monitor.activeWorkspace === null ? -1
		: workspaces.findIndex(w => w.id === monitor.activeWorkspace.id)
	readonly property Item activeItem: activeIndex >= 0 && buttons.count > activeIndex ? buttons.itemAt(activeIndex) : null

	// Anything not listed falls back to the workspace name.
	readonly property var icons: ({ "1": ">_" })

	implicitWidth: Theme.barWidth
	implicitHeight: column.implicitHeight + 8

	Rectangle {
		id: highlight
		anchors.horizontalCenter: parent.horizontalCenter
		y: column.y + (root.activeItem !== null ? root.activeItem.y : 0)
		width: Theme.pillWidth
		height: root.activeItem !== null ? root.activeItem.height : 0
		radius: 10
		color: Theme.accent
		visible: root.activeItem !== null

		Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
		Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
	}

	Column {
		id: column
		y: 4
		width: parent.width
		spacing: 3

		Repeater {
			id: buttons
			model: root.workspaces

			Item {
				id: button

				required property HyprlandWorkspace modelData
				required property int index
				readonly property bool active: index === root.activeIndex

				width: parent.width
				height: active ? 40 : 28

				Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

				Rectangle {
					anchors.centerIn: parent
					width: Theme.pillWidth
					height: parent.height
					radius: 10
					color: button.modelData.urgent ? Theme.error : Theme.fg
					opacity: button.modelData.urgent ? 1 : mouse.containsMouse && !button.active ? 0.1 : 0

					Behavior on opacity { NumberAnimation { duration: 150 } }
				}

				Text {
					anchors.centerIn: parent
					text: root.icons[button.modelData.name] ?? button.modelData.name
					font.family: Theme.font
					font.pixelSize: button.active ? 14 : 12
					font.bold: button.active
					color: button.active || button.modelData.urgent ? Theme.bg
						: mouse.containsMouse ? Theme.fg : Theme.muted

					Behavior on color { ColorAnimation { duration: 200 } }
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
	}

	WheelHandler {
		onWheel: event => BarState.focusWorkspace(event.angleDelta.y > 0 ? "e-1" : "e+1")
	}
}
