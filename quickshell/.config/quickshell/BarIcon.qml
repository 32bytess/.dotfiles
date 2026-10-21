import QtQuick

// One glyph button: hover brightens it and shows `tooltip`, clicks and wheel
// steps are re-emitted. `blink` flashes it like waybar's critical states.
Item {
	id: root

	property string icon
	property color color: Theme.accent
	property string tooltip
	property int size: 15
	property bool blink: false

	signal clicked(int button)
	signal scrolled(int steps)

	implicitWidth: 44
	implicitHeight: label.implicitHeight + 10

	Rectangle {
		id: flash
		anchors.centerIn: parent
		width: 30
		height: parent.height - 2
		radius: 8
		color: Theme.error
		opacity: 0

		SequentialAnimation on opacity {
			running: root.blink
			loops: Animation.Infinite
			onRunningChanged: if (!running) flash.opacity = 0
			NumberAnimation { to: 1; duration: 500; easing.type: Easing.InOutQuad }
			NumberAnimation { to: 0; duration: 500; easing.type: Easing.InOutQuad }
		}
	}

	Text {
		id: label
		anchors.centerIn: parent
		text: root.icon
		font.family: Theme.font
		font.pixelSize: root.size
		color: flash.opacity > 0.5 ? Theme.bg : mouse.containsMouse ? Theme.fg : root.color
		scale: mouse.pressed ? 0.85 : 1

		Behavior on color { ColorAnimation { duration: 150 } }
		Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
	}

	MouseArea {
		id: mouse
		anchors.fill: parent
		hoverEnabled: true
		acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
		cursorShape: Qt.PointingHandCursor
		onClicked: event => root.clicked(event.button)
		onWheel: event => {
			const steps = Math.round(event.angleDelta.y / 120);
			if (steps !== 0)
				root.scrolled(steps);
		}
		onContainsMouseChanged: containsMouse ? Tip.show(root) : Tip.hide(root)
	}
}
