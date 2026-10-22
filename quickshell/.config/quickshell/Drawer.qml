import QtQuick

// Waybar's group drawer: `leader` is always shown, the children slide out
// above it while the pointer is over the group.
Item {
	id: root

	required property Item leader
	default property alias items: drawer.data

	readonly property bool open: hover.hovered

	implicitWidth: Theme.barWidth
	implicitHeight: clipper.height + leaderSlot.height

	HoverHandler {
		id: hover
	}

	Item {
		id: clipper
		width: parent.width
		height: root.open ? drawer.implicitHeight : 0
		clip: true

		Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

		Column {
			id: drawer
			anchors.bottom: parent.bottom
			width: parent.width
			opacity: root.open ? 1 : 0

			Behavior on opacity { NumberAnimation { duration: 200 } }
		}
	}

	Item {
		id: leaderSlot
		anchors.top: clipper.bottom
		width: parent.width
		height: root.leader.implicitHeight
	}

	Component.onCompleted: root.leader.parent = leaderSlot
}
