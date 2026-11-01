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
	readonly property var hidden: ["nm-applet", "blueman"]

	width: Theme.barWidth
	topPadding: 4
	bottomPadding: 4
	spacing: 8

	Repeater {
		id: items
		// The bar's network icon covers these, so their tray icons are dropped.
		model: SystemTray.items.values.filter(i => !root.hidden.includes(i.id))

		Item {
			id: entry

			required property SystemTrayItem modelData
			readonly property string tooltip: modelData.tooltipTitle || modelData.title

			width: Theme.barWidth
			height: 14

			IconImage {
				anchors.centerIn: parent
				implicitSize: 14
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
							Tip.hide(entry);
							root.window.trayMenu.open(item, entry);
						}
					} else {
						item.activate();
					}
				}
			}
		}
	}
}
