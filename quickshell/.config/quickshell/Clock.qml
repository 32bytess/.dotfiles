import QtQuick
import Quickshell

Item {
	id: root

	readonly property string tooltip: Qt.formatDateTime(clock.date, "dddd d MMMM yyyy")

	implicitWidth: 44
	implicitHeight: label.implicitHeight + 6

	SystemClock {
		id: clock
		precision: SystemClock.Minutes
	}

	Text {
		id: label
		anchors.centerIn: parent
		horizontalAlignment: Text.AlignHCenter
		text: Qt.formatDateTime(clock.date, "HH\nmm")
		lineHeight: 0.9
		font.family: Theme.font
		font.pixelSize: 13
		font.bold: true
		color: Theme.fg
	}

	MouseArea {
		anchors.fill: parent
		hoverEnabled: true
		cursorShape: Qt.PointingHandCursor
		onClicked: BarState.run("gnome-calendar")
		onContainsMouseChanged: containsMouse ? Tip.show(root) : Tip.hide(root)
	}
}
