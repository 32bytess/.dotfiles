import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import Quickshell.Widgets

// A tray item's DBus menu drawn in the theme, instead of a platform menu
// (those need QApplication mode, and would ignore the wallust palette).
// Submenus replace the list in place, with a Back row to return.
PopupWindow {
	id: root

	property SystemTrayItem item: null
	property Item anchorItem: null
	property var stack: []

	function open(item, anchorItem) {
		stack = [];
		root.anchorItem = anchorItem;
		root.item = item;
	}

	function close() {
		item = null;
		anchorItem = null;
		stack = [];
	}

	visible: item !== null && item.hasMenu
	implicitWidth: list.implicitWidth + 12
	implicitHeight: list.implicitHeight + 12
	color: "transparent"

	QsMenuOpener {
		id: opener
		menu: root.stack.length > 0 ? root.stack[root.stack.length - 1] : (root.item ? root.item.menu : null)
	}

	// A click anywhere else (or the bar itself) drops the menu.
	HyprlandFocusGrab {
		windows: [root]
		active: root.visible
		onCleared: root.close()
	}

	Rectangle {
		anchors.fill: parent
		color: Theme.bg
		border.width: 1
		border.color: Theme.accent
		radius: 10
		focus: true
		Keys.onEscapePressed: root.close()

		ColumnLayout {
			id: list

			anchors.fill: parent
			anchors.margins: 6
			spacing: 0

			MenuRow {
				visible: root.stack.length > 0
				glyph: "\u{f0141}"
				label: "Back"
				onActivated: root.stack = root.stack.slice(0, -1)
			}

			Repeater {
				model: opener.children.values

				Item {
					id: slot

					required property QsMenuEntry modelData

					Layout.fillWidth: true
					implicitWidth: modelData.isSeparator ? 0 : row.implicitWidth
					implicitHeight: modelData.isSeparator ? 9 : row.implicitHeight

					Rectangle {
						visible: slot.modelData.isSeparator
						anchors.verticalCenter: parent.verticalCenter
						width: parent.width
						height: 1
						color: Qt.alpha(Theme.accent, 0.35)
					}

					MenuRow {
						id: row

						readonly property QsMenuEntry entry: slot.modelData

						visible: !entry.isSeparator
						width: parent.width
						enabled: entry.enabled
						icon: entry.icon
						label: entry.text
						glyph: entry.buttonType === QsMenuButtonType.CheckBox
							? (entry.checkState === Qt.Checked ? "\u{f0132}" : "\u{f0131}")
							: entry.buttonType === QsMenuButtonType.RadioButton
								? (entry.checkState === Qt.Checked ? "\u{f043e}" : "\u{f012f}")
								: ""
						submenu: entry.hasChildren
						onActivated: {
							if (entry.hasChildren) {
								root.stack = root.stack.concat([entry]);
							} else {
								entry.triggered();
								root.close();
							}
						}
					}
				}
			}
		}
	}

	component MenuRow: Rectangle {
		id: menuRow

		property string icon: ""
		property string glyph: ""
		property string label: ""
		property bool submenu: false
		signal activated

		Layout.fillWidth: true
		implicitWidth: content.implicitWidth + 16
		implicitHeight: 26
		radius: 6
		color: mouse.containsMouse && enabled ? Qt.alpha(Theme.accent, 0.25) : "transparent"
		opacity: enabled ? 1 : 0.45

		RowLayout {
			id: content

			anchors.fill: parent
			anchors.leftMargin: 8
			anchors.rightMargin: 8
			spacing: 8

			Text {
				visible: menuRow.glyph !== ""
				text: menuRow.glyph
				color: Theme.accent
				font.family: Theme.font
				font.pixelSize: 14
			}

			IconImage {
				visible: menuRow.icon !== ""
				implicitSize: 16
				source: menuRow.icon
			}

			Text {
				Layout.fillWidth: true
				Layout.minimumWidth: 120
				text: menuRow.label.replace(/_(?!_)/g, "")
				color: Theme.fg
				font.family: Theme.font
				font.pixelSize: 13
			}

			Text {
				visible: menuRow.submenu
				text: "\u{f0142}"
				color: Theme.muted
				font.family: Theme.font
				font.pixelSize: 14
			}
		}

		MouseArea {
			id: mouse
			anchors.fill: parent
			hoverEnabled: true
			onClicked: if (menuRow.enabled) menuRow.activated()
		}
	}
}
