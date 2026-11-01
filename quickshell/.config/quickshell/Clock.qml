import QtQuick
import Quickshell

// Hours over minutes, then day of month over month.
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
		radius: 6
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

		Item {
			width: 1
			height: 6
		}

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			text: Qt.formatDateTime(clock.date, "dd")
			font.family: Theme.font
			font.pixelSize: 9
			color: Theme.fg
		}

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			text: Qt.formatDateTime(clock.date, "MMM").toLowerCase()
			font.family: Theme.font
			font.pixelSize: 7
			font.bold: true
			color: Theme.muted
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
