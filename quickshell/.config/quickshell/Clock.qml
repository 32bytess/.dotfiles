import QtQuick
import Quickshell

// Hours over minutes, then weekday and day of month.
Item {
	id: root

	readonly property string tooltip: Qt.formatDateTime(clock.date, "dddd d MMMM yyyy")

	implicitWidth: Theme.barWidth
	implicitHeight: column.implicitHeight + 10

	SystemClock {
		id: clock
		precision: SystemClock.Minutes
	}

	Rectangle {
		anchors.centerIn: parent
		width: Theme.pillWidth
		height: parent.height - 4
		radius: 10
		color: Theme.fg
		opacity: mouse.containsMouse ? 0.1 : 0

		Behavior on opacity { NumberAnimation { duration: 150 } }
	}

	Column {
		id: column
		anchors.centerIn: parent
		spacing: -2

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			text: Qt.formatDateTime(clock.date, "HH")
			font.family: Theme.font
			font.pixelSize: 17
			font.bold: true
			color: Theme.fg
		}

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			text: Qt.formatDateTime(clock.date, "mm")
			font.family: Theme.font
			font.pixelSize: 17
			color: Theme.accent
		}

		Item {
			width: 1
			height: 6
		}

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			text: Qt.formatDateTime(clock.date, "ddd").toUpperCase()
			font.family: Theme.font
			font.pixelSize: 9
			font.bold: true
			color: Theme.muted
		}

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			text: Qt.formatDateTime(clock.date, "d")
			font.family: Theme.font
			font.pixelSize: 11
			color: Theme.fg
		}
	}

	MouseArea {
		id: mouse
		anchors.fill: parent
		hoverEnabled: true
		cursorShape: Qt.PointingHandCursor
		onClicked: BarState.run("gnome-calendar")
		onContainsMouseChanged: containsMouse ? Tip.show(root) : Tip.hide(root)
	}
}
