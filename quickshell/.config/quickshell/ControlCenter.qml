import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Wayland

// Super+N panel, a port of the swaync control center: quick toggles, volume,
// brightness, media, notification history and power actions. The surface
// covers the whole monitor so a click outside the panel (or Escape) closes it.
PanelWindow {
	id: root

	// 0 = hidden, 1 = open; drives the slide.
	property real shown: Notifs.centerOpen ? 1 : 0
	Behavior on shown {
		NumberAnimation {
			duration: Notifs.centerOpen ? 300 : 220
			easing.type: Notifs.centerOpen ? Easing.OutCubic : Easing.InCubic
		}
	}

	readonly property PwNode sink: Pipewire.defaultAudioSink
	readonly property bool sinkReady: sink !== null && sink.audio !== null
	readonly property var players: Mpris.players.values
	readonly property MprisPlayer player: players.find(p => p.isPlaying) ?? players[0] ?? null

	property var toggles: ({ bt: false, wifi: false, vpn: false, plane: false })
	property real brightness: -1
	property string idleMode: "normal"
	property string idleBlank: "15"

	screen: Notifs.screen
	visible: shown > 0
	anchors {
		top: true
		bottom: true
		left: true
		right: true
	}
	exclusionMode: ExclusionMode.Normal
	exclusiveZone: 0
	color: "transparent"

	WlrLayershell.namespace: "qs-control-center"
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.keyboardFocus: Notifs.centerOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

	PwObjectTracker {
		objects: root.sink !== null ? [root.sink] : []
	}

	function sh(cmd) {
		BarState.run(cmd);
		refreshLater.restart();
	}

	Connections {
		target: Notifs
		function onCenterOpenChanged() {
			if (Notifs.centerOpen) {
				togglePoll.refresh();
				idlePoll.refresh();
				backlight.refresh();
			}
		}
	}

	Timer {
		id: refreshLater
		interval: 700
		onTriggered: {
			togglePoll.refresh();
			idlePoll.refresh();
		}
	}

	Poll {
		id: togglePoll
		command: ["sh", "-c", `
			bluetoothctl show | grep -q 'Powered: yes' && echo true || echo false
			nmcli radio wifi | grep -q enabled && echo true || echo false
			"$HOME/.local/bin/nordvpn-waybar" active 2>/dev/null || echo false`]
		onOutputChanged: {
			const l = output.split("\n").map(s => s.trim() === "true");
			root.toggles = { bt: l[0], wifi: l[1], vpn: l[2], plane: !l[0] && !l[1] };
		}
	}

	// idle-mode owns swayidle: prints "<normal|nolock|awake> <minutes|never>".
	Poll {
		id: idlePoll
		command: ["sh", "-c", "$HOME/.local/bin/idle-mode"]
		onOutputChanged: {
			const f = output.split(" ");
			root.idleMode = f[0] || "normal";
			root.idleBlank = f[1] || "15";
		}
	}

	Poll {
		id: backlight
		command: ["sh", "-c", "brightnessctl -m -c backlight 2>/dev/null | cut -d, -f4"]
		onOutputChanged: root.brightness = output === "" ? -1 : parseInt(output) / 100
	}

	// Coalesce slider drags into one brightnessctl call per 60ms.
	Timer {
		id: brightnessApply
		interval: 60
		onTriggered: BarState.run("brightnessctl -q -c backlight set " + Math.max(1, Math.round(root.brightness * 100)) + "%")
	}

	MouseArea {
		anchors.fill: parent
		onClicked: Notifs.centerOpen = false
	}

	Item {
		anchors.fill: parent
		focus: Notifs.centerOpen
		Keys.onEscapePressed: Notifs.centerOpen = false
	}

	Rectangle {
		id: panel

		x: 8 - (width + 24) * (1 - root.shown)
		y: 8
		width: 400
		height: parent.height - 16
		opacity: 0.4 + 0.6 * root.shown
		radius: 14
		color: Theme.bg
		border.width: 1
		border.color: Theme.accent

		// Swallow clicks so they don't reach the close-on-outside area.
		MouseArea {
			anchors.fill: parent
		}

		ColumnLayout {
			anchors.fill: parent
			anchors.margins: 16
			spacing: 14

			RowLayout {
				Layout.fillWidth: true

				Text {
					Layout.fillWidth: true
					text: "Notifications"
					font.family: Theme.font
					font.pixelSize: 16
					font.bold: true
					color: Theme.fg
				}

				Rectangle {
					implicitWidth: clearLabel.implicitWidth + 20
					implicitHeight: clearLabel.implicitHeight + 10
					radius: 8
					visible: Notifs.count > 0
					color: clear.containsMouse ? Theme.accent : Theme.surface

					Behavior on color { ColorAnimation { duration: 120 } }

					Text {
						id: clearLabel
						anchors.centerIn: parent
						text: "Clear All"
						font.family: Theme.font
						font.pixelSize: 12
						color: clear.containsMouse ? Theme.bg : Theme.fg
					}

					MouseArea {
						id: clear
						anchors.fill: parent
						hoverEnabled: true
						cursorShape: Qt.PointingHandCursor
						onClicked: Notifs.clearAll()
					}
				}
			}

			GridLayout {
				Layout.fillWidth: true
				columns: 6
				columnSpacing: 8

				Repeater {
					model: [
						{ icon: "\u{f00af}", label: "BT", on: root.toggles.bt,
							cmd: "bluetoothctl show | grep -q 'Powered: yes' && bluetoothctl power off || bluetoothctl power on" },
						{ icon: "\u{f0928}", label: "Wi-Fi", on: root.toggles.wifi,
							cmd: "nmcli radio wifi | grep -q enabled && nmcli radio wifi off || nmcli radio wifi on" },
						{ icon: "\u{f099d}", label: "VPN", on: root.toggles.vpn,
							cmd: "$HOME/.local/bin/nordvpn-waybar toggle" },
						{ icon: "\u{f001d}", label: "Plane", on: root.toggles.plane,
							cmd: "bluetoothctl show | grep -q 'Powered: yes' && bluetoothctl power off; nmcli radio wifi | grep -q enabled && nmcli radio wifi off" },
						{ icon: "\u{f009b}", label: "DND", on: Notifs.dnd, cmd: "" },
						{ icon: { normal: "\u{f033e}", nolock: "\u{f033f}", awake: "\u{f0176}" }[root.idleMode],
							label: { normal: "Idle", nolock: "No lock", awake: "Awake" }[root.idleMode],
							on: root.idleMode !== "normal",
							cmd: "$HOME/.local/bin/idle-mode cycle" },
					]

					Rectangle {
						required property var modelData

						Layout.fillWidth: true
						implicitHeight: 58
						radius: 12
						color: modelData.on ? Theme.accent : toggle.containsMouse ? Qt.tint(Theme.surface, Qt.alpha(Theme.fg, 0.08)) : Theme.surface

						Behavior on color { ColorAnimation { duration: 180 } }

						Column {
							anchors.centerIn: parent
							spacing: 2

							Text {
								anchors.horizontalCenter: parent.horizontalCenter
								text: modelData.icon
								font.family: Theme.font
								font.pixelSize: 18
								color: modelData.on ? Theme.bg : Theme.fg
							}

							Text {
								anchors.horizontalCenter: parent.horizontalCenter
								text: modelData.label
								font.family: Theme.font
								font.pixelSize: 10
								color: modelData.on ? Theme.bg : Theme.muted
							}
						}

						MouseArea {
							id: toggle
							anchors.fill: parent
							hoverEnabled: true
							cursorShape: Qt.PointingHandCursor
							onClicked: {
								if (modelData.cmd === "")
									Notifs.dnd = !Notifs.dnd;
								else
									root.sh(modelData.cmd);
							}
						}
					}
				}
			}

			// How long until the screens go black; awake never idles, so hidden there.
			RowLayout {
				Layout.fillWidth: true
				visible: root.idleMode !== "awake"
				spacing: 6

				Text {
					text: "\u{f0379}"
					font.family: Theme.font
					font.pixelSize: 16
					color: Theme.muted
				}

				Repeater {
					model: [
						{ label: "5m", value: "5" },
						{ label: "10m", value: "10" },
						{ label: "15m", value: "15" },
						{ label: "30m", value: "30" },
						{ label: "1h", value: "60" },
						{ label: "Never", value: "never" },
					]

					Rectangle {
						required property var modelData
						readonly property bool on: root.idleBlank === modelData.value

						Layout.fillWidth: true
						implicitHeight: blankLabel.implicitHeight + 10
						radius: 8
						color: on ? Theme.accent : blankArea.containsMouse ? Qt.tint(Theme.surface, Qt.alpha(Theme.fg, 0.08)) : Theme.surface

						Behavior on color { ColorAnimation { duration: 150 } }

						Text {
							id: blankLabel
							anchors.centerIn: parent
							text: modelData.label
							font.family: Theme.font
							font.pixelSize: 11
							color: parent.on ? Theme.bg : Theme.fg
						}

						MouseArea {
							id: blankArea
							anchors.fill: parent
							hoverEnabled: true
							cursorShape: Qt.PointingHandCursor
							onClicked: {
								root.idleBlank = modelData.value;
								root.sh("$HOME/.local/bin/idle-mode blank " + modelData.value);
							}
						}
					}
				}
			}

			HSlider {
				Layout.fillWidth: true
				visible: root.sinkReady
				icon: root.sinkReady && root.sink.audio.muted ? "\u{f075f}" : "\u{f057e}"
				dimmed: root.sinkReady && root.sink.audio.muted
				value: root.sinkReady ? root.sink.audio.volume : 0
				onMoved: v => root.sink.audio.volume = v
				onIconClicked: root.sink.audio.muted = !root.sink.audio.muted
			}

			HSlider {
				Layout.fillWidth: true
				visible: root.brightness >= 0
				icon: "\u{f00e0}"
				value: Math.max(0, root.brightness)
				onMoved: v => {
					root.brightness = v;
					if (!brightnessApply.running)
						brightnessApply.start();
				}
			}

			// Media
			Rectangle {
				Layout.fillWidth: true
				implicitHeight: 84
				visible: root.player !== null
				radius: 12
				color: Theme.surface

				RowLayout {
					anchors.fill: parent
					anchors.margins: 10
					spacing: 12

					Rectangle {
						implicitWidth: 64
						implicitHeight: 64
						radius: 8
						color: Theme.bg
						clip: true

						Image {
							anchors.fill: parent
							source: root.player?.trackArtUrl ?? ""
							fillMode: Image.PreserveAspectCrop
							asynchronous: true
						}
					}

					ColumnLayout {
						Layout.fillWidth: true
						spacing: 2

						Text {
							Layout.fillWidth: true
							text: root.player?.trackTitle || root.player?.identity || ""
							elide: Text.ElideRight
							font.family: Theme.font
							font.pixelSize: 13
							font.bold: true
							color: Theme.fg
						}

						Text {
							Layout.fillWidth: true
							text: root.player?.trackArtist ?? ""
							elide: Text.ElideRight
							font.family: Theme.font
							font.pixelSize: 11
							color: Theme.muted
						}

						Row {
							spacing: 18

							Repeater {
								model: [
									{ icon: "\u{f04ae}", act: () => root.player.previous() },
									{ icon: root.player?.isPlaying ? "\u{f03e4}" : "\u{f040a}", act: () => root.player.togglePlaying() },
									{ icon: "\u{f04ad}", act: () => root.player.next() },
								]

								Text {
									required property var modelData

									text: modelData.icon
									font.family: Theme.font
									font.pixelSize: 18
									color: media.containsMouse ? Theme.fg : Theme.accent

									MouseArea {
										id: media
										anchors.fill: parent
										anchors.margins: -4
										hoverEnabled: true
										cursorShape: Qt.PointingHandCursor
										onClicked: parent.modelData.act()
									}
								}
							}
						}
					}
				}
			}

			// History, newest first.
			ListView {
				Layout.fillWidth: true
				Layout.fillHeight: true
				clip: true
				spacing: 8
				model: Notifs.history.slice().reverse()

				delegate: NotificationCard {
					required property var modelData

					width: ListView.view.width
					notif: modelData
				}

				Text {
					anchors.centerIn: parent
					visible: Notifs.count === 0
					text: "\u{f009a}\n\nNo notifications"
					horizontalAlignment: Text.AlignHCenter
					font.family: Theme.font
					font.pixelSize: 13
					color: Theme.muted
				}
			}

			RowLayout {
				Layout.fillWidth: true
				spacing: 8

				Repeater {
					model: [
						{ icon: "\u{f033e}", label: "Lock", cmd: "loginctl lock-session" },
						{ icon: "\u{f0343}", label: "Logout", cmd: "loginctl terminate-session \"$XDG_SESSION_ID\"" },
						{ icon: "\u{f0709}", label: "Reboot", cmd: "systemctl reboot" },
						{ icon: "\u{f0425}", label: "Off", cmd: "systemctl poweroff" },
					]

					Rectangle {
						required property var modelData

						Layout.fillWidth: true
						implicitHeight: 52
						radius: 12
						color: power.containsMouse ? (modelData.label === "Off" ? Theme.error : Theme.accent) : Theme.surface

						Behavior on color { ColorAnimation { duration: 150 } }

						Column {
							anchors.centerIn: parent
							spacing: 2

							Text {
								anchors.horizontalCenter: parent.horizontalCenter
								text: modelData.icon
								font.family: Theme.font
								font.pixelSize: 16
								color: power.containsMouse ? Theme.bg : Theme.fg
							}

							Text {
								anchors.horizontalCenter: parent.horizontalCenter
								text: modelData.label
								font.family: Theme.font
								font.pixelSize: 10
								color: power.containsMouse ? Theme.bg : Theme.muted
							}
						}

						MouseArea {
							id: power
							anchors.fill: parent
							hoverEnabled: true
							cursorShape: Qt.PointingHandCursor
							onClicked: {
								Notifs.centerOpen = false;
								BarState.run(modelData.cmd);
							}
						}
					}
				}
			}
		}
	}
}
