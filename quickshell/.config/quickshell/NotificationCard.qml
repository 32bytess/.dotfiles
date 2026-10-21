import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Notifications
import Quickshell.Widgets

// One notification, used by both the popups and the control center.
Rectangle {
	id: root

	// Null once the sender closes it, while the popup animates out.
	required property Notification notif
	readonly property bool critical: notif?.urgency === NotificationUrgency.Critical
	readonly property alias hovered: hover.hovered

	implicitHeight: content.implicitHeight + 24
	radius: 12
	color: hover.hovered ? Qt.tint(Theme.bg, Qt.alpha(Theme.fg, 0.05)) : Theme.bg
	border.width: 1
	border.color: critical ? Theme.error : Theme.accent

	Behavior on color { ColorAnimation { duration: 150 } }

	HoverHandler {
		id: hover
	}

	MouseArea {
		anchors.fill: parent
		acceptedButtons: Qt.LeftButton | Qt.MiddleButton
		cursorShape: Qt.PointingHandCursor
		onClicked: event => event.button === Qt.MiddleButton ? root.notif.dismiss() : Notifs.activate(root.notif)
	}

	RowLayout {
		id: content

		anchors.fill: parent
		anchors.margins: 12
		spacing: 12

		IconImage {
			readonly property string src: Notifs.iconFor(root.notif)
			Layout.alignment: Qt.AlignTop
			implicitSize: 40
			source: src
			visible: src !== ""
		}

		ColumnLayout {
			Layout.fillWidth: true
			Layout.alignment: Qt.AlignTop
			spacing: 3

			RowLayout {
				Layout.fillWidth: true

				Text {
					Layout.fillWidth: true
					text: root.notif?.appName ?? ""
					elide: Text.ElideRight
					font.family: Theme.font
					font.pixelSize: 11
					color: Theme.muted
				}

				Text {
					text: "\u{f0156}"
					font.family: Theme.font
					font.pixelSize: 14
					color: close.containsMouse ? Theme.error : Theme.muted

					MouseArea {
						id: close
						anchors.fill: parent
						anchors.margins: -4
						hoverEnabled: true
						cursorShape: Qt.PointingHandCursor
						onClicked: root.notif.dismiss()
					}
				}
			}

			Text {
				Layout.fillWidth: true
				text: root.notif?.summary ?? ""
				visible: text !== ""
				wrapMode: Text.Wrap
				maximumLineCount: 2
				elide: Text.ElideRight
				font.family: Theme.font
				font.pixelSize: 13
				font.bold: true
				color: Theme.fg
			}

			Text {
				Layout.fillWidth: true
				text: root.notif?.body ?? ""
				visible: text !== ""
				textFormat: Text.StyledText
				wrapMode: Text.Wrap
				maximumLineCount: 5
				elide: Text.ElideRight
				font.family: Theme.font
				font.pixelSize: 12
				color: Qt.alpha(Theme.fg, 0.8)
				onLinkActivated: link => Qt.openUrlExternally(link)
			}

			Flow {
				Layout.fillWidth: true
				Layout.topMargin: 4
				spacing: 6
				visible: actions.count > 0

				Repeater {
					id: actions
					model: (root.notif?.actions ?? []).filter(a => a.identifier !== "default")

					Rectangle {
						required property NotificationAction modelData

						width: label.implicitWidth + 20
						height: label.implicitHeight + 10
						radius: 8
						color: action.containsMouse ? Theme.accent : Theme.surface

						Behavior on color { ColorAnimation { duration: 120 } }

						Text {
							id: label
							anchors.centerIn: parent
							text: parent.modelData.text
							font.family: Theme.font
							font.pixelSize: 12
							color: action.containsMouse ? Theme.bg : Theme.fg
						}

						MouseArea {
							id: action
							anchors.fill: parent
							hoverEnabled: true
							cursorShape: Qt.PointingHandCursor
							onClicked: parent.modelData.invoke()
						}
					}
				}
			}
		}
	}
}
