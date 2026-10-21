import QtQuick
import Quickshell
import Quickshell.Wayland

// Popups in the top-left corner of the focused monitor, next to the bar.
// The surface is as tall as the screen but its input mask covers only the
// cards, so the rest stays click-through.
PanelWindow {
	id: root

	screen: Notifs.screen
	anchors {
		top: true
		left: true
		bottom: true
	}
	margins {
		top: 8
		left: 8
		bottom: 8
	}
	// Placed beside the bar's exclusive zone, without reserving any itself.
	exclusionMode: ExclusionMode.Normal
	exclusiveZone: 0
	implicitWidth: 380
	color: "transparent"
	visible: Notifs.popups.count > 0 || list.removing

	WlrLayershell.namespace: "qs-notifications"
	WlrLayershell.layer: WlrLayer.Overlay

	mask: Region {
		item: list.contentItem
	}

	ListView {
		id: list

		property bool removing: false

		anchors.fill: parent
		model: Notifs.popups
		spacing: 8
		interactive: false

		delegate: NotificationCard {
			id: card

			required property int nid
			readonly property real seconds: notif ? Notifs.timeout(notif) : 0

			notif: Notifs.byId[nid] ?? null
			width: 360

			Timer {
				interval: card.seconds * 1000
				running: card.seconds > 0 && !card.hovered
				onTriggered: {
					// Transient ones never reach the history; the rest stay
					// there after their popup goes.
					if (card.notif && card.notif.transient)
						card.notif.expire();
					else
						Notifs.dropPopup(card.nid);
				}
			}
		}

		add: Transition {
			NumberAnimation { property: "x"; from: -380; duration: 320; easing.type: Easing.OutCubic }
			NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 220 }
		}

		remove: Transition {
			SequentialAnimation {
				PropertyAction { target: list; property: "removing"; value: true }
				ParallelAnimation {
					NumberAnimation { property: "x"; to: -380; duration: 260; easing.type: Easing.InCubic }
					NumberAnimation { property: "opacity"; to: 0; duration: 260 }
				}
				PropertyAction { target: list; property: "removing"; value: false }
			}
		}

		displaced: Transition {
			NumberAnimation { property: "y"; duration: 260; easing.type: Easing.OutCubic }
		}
	}
}
