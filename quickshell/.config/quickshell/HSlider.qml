import QtQuick
import QtQuick.Layouts

// Icon + horizontal slider, 0-1. `moved` fires while dragging or scrolling.
RowLayout {
	id: root

	property string icon
	property real value
	property bool dimmed: false

	signal moved(real value)
	signal iconClicked

	spacing: 12

	Text {
		Layout.preferredWidth: 20
		text: root.icon
		font.family: Theme.font
		font.pixelSize: 16
		color: root.dimmed ? Theme.muted : Theme.accent

		MouseArea {
			anchors.fill: parent
			cursorShape: Qt.PointingHandCursor
			onClicked: root.iconClicked()
		}
	}

	Item {
		Layout.fillWidth: true
		implicitHeight: 20

		Rectangle {
			id: track
			anchors.verticalCenter: parent.verticalCenter
			width: parent.width
			height: 6
			radius: 3
			color: Theme.surface

			Rectangle {
				width: parent.width * Math.max(0, Math.min(1, root.value))
				height: parent.height
				radius: 3
				color: root.dimmed ? Theme.muted : Theme.accent

				Behavior on width { NumberAnimation { duration: 90 } }
			}
		}

		Rectangle {
			x: track.width * Math.max(0, Math.min(1, root.value)) - width / 2
			anchors.verticalCenter: parent.verticalCenter
			width: drag.pressed ? 16 : 12
			height: width
			radius: width / 2
			color: Theme.fg

			Behavior on width { NumberAnimation { duration: 120 } }
		}

		MouseArea {
			id: drag
			anchors.fill: parent
			cursorShape: Qt.PointingHandCursor
			function set(x) {
				root.moved(Math.max(0, Math.min(1, x / track.width)));
			}
			onPressed: event => set(event.x)
			onPositionChanged: event => set(event.x)
			onWheel: event => root.moved(Math.max(0, Math.min(1, root.value + 0.05 * Math.round(event.angleDelta.y / 120))))
		}
	}

	Text {
		Layout.preferredWidth: 36
		horizontalAlignment: Text.AlignRight
		text: Math.round(root.value * 100) + "%"
		font.family: Theme.font
		font.pixelSize: 11
		color: Theme.muted
	}
}
