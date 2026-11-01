import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// The bar: one fixed-width column on the left edge, always open.
PanelWindow {
	id: bar

	required property ShellScreen modelData

	readonly property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
	readonly property alias trayMenu: trayMenu

	screen: modelData
	anchors {
		left: true
		top: true
		bottom: true
	}
	implicitWidth: Theme.barWidth
	exclusiveZone: Theme.barWidth
	color: Theme.bg

	WlrLayershell.namespace: "qs-bar"
	WlrLayershell.layer: WlrLayer.Top

	Item {
		id: content

		anchors.fill: parent

		Clock {
			anchors.top: parent.top
			anchors.topMargin: 6
		}

		Workspaces {
			anchors.centerIn: parent
			monitor: bar.monitor
		}

		Column {
			anchors.bottom: parent.bottom
			anchors.bottomMargin: 6
			spacing: 2

			Tray {
				window: bar
			}

			SystemStats {}
			Connectivity {}
			Audio {}
			Battery {}
			Notifications {}
		}
	}

	// One tooltip per bar, shown for whichever of its items Tip points at.
	PopupWindow {
		id: tipWindow

		readonly property Item target: Tip.target !== null && bar.owns(Tip.target) ? Tip.target : null
		readonly property string text: target !== null ? target.tooltip : ""

		visible: text !== "" && !trayMenu.visible
		anchor.window: bar
		anchor.rect.x: bar.width + 6
		anchor.rect.y: target !== null
			? Math.max(0, target.mapToItem(content, 0, target.height / 2).y - implicitHeight / 2)
			: 0
		implicitWidth: tipText.implicitWidth + 16
		implicitHeight: tipText.implicitHeight + 10
		color: "transparent"

		Rectangle {
			anchors.fill: parent
			color: Theme.bg
			border.width: 1
			border.color: Theme.accent
			radius: 10

			Text {
				id: tipText
				anchors.centerIn: parent
				text: tipWindow.text
				color: Theme.fg
				font.family: Theme.font
				font.pixelSize: 13
			}
		}
	}

	TrayMenu {
		id: trayMenu

		anchor.window: bar
		anchor.rect.x: bar.width + 6
		anchor.rect.y: anchorItem !== null
			? Math.max(0, Math.min(bar.height - implicitHeight,
				anchorItem.mapToItem(content, 0, anchorItem.height / 2).y - implicitHeight / 2))
			: 0
	}

	function owns(item) {
		for (let p = item; p; p = p.parent) {
			if (p === content)
				return true;
		}
		return false;
	}
}
