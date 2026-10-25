import QtQuick

// One glyph button, optionally with a small value under it (`label`). Hover
// lights a pill behind it and shows `tooltip`; clicks and wheel steps are
// re-emitted. `blink` flashes it like waybar's critical states.
Item {
	id: root

	property string icon
	property string label
	property color color: Theme.accent
	property string tooltip
	property int size: 16
	property bool blink: false
	// Whether the module applies on this machine at all. `visible` can't say,
	// since it also goes false whenever the open bar is hidden.
	property bool present: true

	signal clicked(int button)
	signal scrolled(int steps)

	implicitWidth: Theme.barWidth
	implicitHeight: column.implicitHeight + 12

	Rectangle {
		id: pill
		anchors.centerIn: parent
		width: Theme.pillWidth
		height: parent.height - 4
		radius: 10
		color: flash.opacity > 0 ? Theme.error : Theme.fg
		opacity: flash.opacity > 0 ? flash.opacity : mouse.containsMouse ? 0.1 : 0

		Behavior on opacity {
			enabled: flash.opacity === 0
			NumberAnimation { duration: 150 }
		}
	}

	// Drives the critical blink; `pill` follows its opacity.
	QtObject {
		id: flash
		property real opacity: 0

		property SequentialAnimation anim: SequentialAnimation {
			running: root.blink
			loops: Animation.Infinite
			onRunningChanged: if (!running) flash.opacity = 0
			NumberAnimation { target: flash; property: "opacity"; to: 1; duration: 500; easing.type: Easing.InOutQuad }
			NumberAnimation { target: flash; property: "opacity"; to: 0; duration: 500; easing.type: Easing.InOutQuad }
		}
	}

	Column {
		id: column
		anchors.centerIn: parent
		spacing: 1
		scale: mouse.pressed ? 0.88 : 1

		Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			text: root.icon
			font.family: Theme.font
			font.pixelSize: root.size
			color: flash.opacity > 0.5 ? Theme.bg : mouse.containsMouse ? Theme.fg : root.color

			Behavior on color { ColorAnimation { duration: 150 } }
		}

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			visible: root.label !== ""
			text: root.label
			font.family: Theme.font
			font.pixelSize: 9
			font.bold: true
			color: flash.opacity > 0.5 ? Theme.bg : Qt.alpha(Theme.fg, 0.75)
		}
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
