import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets

// Quickshell owns org.kde.StatusNotifierWatcher while this is loaded, which
// is what autostart.lua waits for before starting nm-applet and blueman.
Column {
	id: root

	required property QsWindow window
	readonly property alias count: items.count

	width: Theme.barWidth
	topPadding: 4
	bottomPadding: 4
	spacing: 8

	Repeater {
		id: items
		model: SystemTray.items.values

		Item {
			id: entry

			required property SystemTrayItem modelData
			readonly property string tooltip: modelData.tooltipTitle || modelData.title

			width: Theme.barWidth
			height: 18

			IconImage {
				anchors.centerIn: parent
				implicitSize: 18
				source: entry.modelData.icon
				scale: mouse.containsMouse ? 1.12 : 1

				Behavior on scale { NumberAnimation { duration: 120 } }
			}

			MouseArea {
				id: mouse
				anchors.fill: parent
				hoverEnabled: true
				acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
				onContainsMouseChanged: containsMouse ? Tip.show(entry) : Tip.hide(entry)
				onClicked: event => {
					const item = entry.modelData;
					if (event.button === Qt.MiddleButton) {
						item.secondaryActivate();
					} else if (event.button === Qt.RightButton || item.onlyMenu) {
						if (item.hasMenu) {
							const p = entry.mapToItem(null, entry.width + 8, 0);
							item.display(root.window, p.x, p.y);
						}
					} else {
						item.activate();
					}
				}
			}
		}
	}
}
