import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// The surface is always wide enough for the open bar; only `island` changes
// size on screen. Resizing the layer surface itself every frame is what makes bars
// stutter, so the animation stays inside Qt Quick and the input mask follows
// the island, leaving the rest of the surface click-through.
PanelWindow {
	id: bar

	required property ShellScreen modelData

	readonly property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
	readonly property bool pinned: monitor !== null && BarState.pinned.indexOf(monitor.name) >= 0
	property bool hoverHeld: false
	// An open tray menu holds the bar open: the pointer leaves it to reach the menu.
	readonly property bool expanded: pinned || hoverHeld || trayMenu.visible
	readonly property alias trayMenu: trayMenu

	// 0 = strip, 1 = open bar. Everything visual is derived from this.
	property real progress: expanded ? 1 : 0
	Behavior on progress {
		NumberAnimation {
			duration: bar.expanded ? 420 : 320
			easing.type: bar.expanded ? Easing.OutQuart : Easing.InOutCubic
		}
	}

	// Eased 0..1 ramp of `progress` across [from, to], so the strip and the
	// open bar crossfade instead of one popping out before the other appears.
	function fade(from, to) {
		const t = Math.max(0, Math.min(1, (progress - from) / (to - from)));
		return t * t * (3 - 2 * t);
	}

	readonly property int stripWidth: 20
	readonly property int openWidth: Theme.barWidth

	screen: modelData
	anchors {
		left: true
		top: true
		bottom: true
	}
	implicitWidth: openWidth
	// Windows make room for the open bar too. The zone jumps to its final
	// size and Hyprland animates the windows across; following `progress`
	// would resize every window on every frame.
	exclusiveZone: expanded ? openWidth : stripWidth
	color: "transparent"

	WlrLayershell.namespace: "qs-bar"
	WlrLayershell.layer: WlrLayer.Top

	mask: Region {
		item: hotZone
	}

	// Short open delay so sweeping the pointer past the edge doesn't pop the
	// bar; a longer close delay so leaving it for a moment doesn't drop it.
	Timer {
		id: openTimer
		interval: 120
		onTriggered: bar.hoverHeld = true
	}

	Timer {
		id: closeTimer
		interval: 350
		onTriggered: bar.hoverHeld = false
	}

	Item {
		id: hotZone

		height: parent.height
		// A few pixels wider than the strip, so it is easy to hit.
		width: Math.max(22, island.x + island.width + 2)

		HoverHandler {
			onHoveredChanged: {
				if (hovered) {
					closeTimer.stop();
					openTimer.restart();
				} else {
					openTimer.stop();
					closeTimer.restart();
				}
			}
		}

		Rectangle {
			id: island

			width: bar.stripWidth + (bar.openWidth - bar.stripWidth) * bar.progress
			height: parent.height
			color: Theme.bg
			clip: true

			// Flush with the screen edge and full height, so only the inner
			// side gets an outline.
			Rectangle {
				z: 1
				anchors.right: parent.right
				width: 1
				height: parent.height
				color: Qt.alpha(Theme.accent, bar.progress)
			}

			Strip {
				width: bar.stripWidth
				height: parent.height
				monitor: bar.monitor
				status: [connectivity.leader, audio.leader, battery, notifications]
				x: 8 * bar.progress
				opacity: 1 - bar.fade(0, 0.5)
				visible: opacity > 0
			}

			Item {
				id: full

				width: bar.openWidth
				height: parent.height
				x: -14 * (1 - bar.progress)
				opacity: bar.fade(0.25, 1)
				visible: opacity > 0

				// Groups share the bar's background; only spacing separates them.
				Column {
					anchors.top: parent.top
					anchors.topMargin: 6
					anchors.horizontalCenter: parent.horizontalCenter
					spacing: 10

					Group {
						BarIcon {
							icon: "\u{f30a}"
							size: 20
							onClicked: BarState.run("pkill rofi || rofi -show drun")
						}

						Clock {}
					}
				}

				Group {
					anchors.centerIn: parent

					Workspaces {
						monitor: bar.monitor
					}
				}

				Column {
					anchors.bottom: parent.bottom
					anchors.bottomMargin: 6
					anchors.horizontalCenter: parent.horizontalCenter
					spacing: 10

					Group {
						SystemStats {}
						Media {}
					}

					Group {
						visible: tray.count > 0

						Tray {
							id: tray
							window: bar
						}
					}

					Group {
						Language {}
						Connectivity { id: connectivity }
						Audio { id: audio }
						Battery { id: battery }
					}

					Group {
						Notifications { id: notifications }

						BarIcon {
							icon: "\u{f0425}"
							color: Theme.error
							onClicked: BarState.run("$HOME/.config/hypr/scripts/power-menu")
						}
					}
				}
			}
		}
	}

	// One tooltip per bar, shown for whichever of its items Tip points at.
	PopupWindow {
		id: tipWindow

		readonly property Item target: Tip.target !== null && bar.owns(Tip.target) ? Tip.target : null
		readonly property string text: target !== null ? target.tooltip : ""

		visible: text !== "" && bar.expanded && !trayMenu.visible
		anchor.window: bar
		anchor.rect.x: island.x + island.width + 6
		anchor.rect.y: target !== null
			? Math.max(0, target.mapToItem(hotZone, 0, target.height / 2).y - implicitHeight / 2)
			: 0
		implicitWidth: tipText.implicitWidth + 16
		implicitHeight: tipText.implicitHeight + 10
		color: "transparent"

		Rectangle {
			anchors.fill: parent
			color: Theme.bg
			border.width: 1
			border.color: Theme.accent
			radius: 10

			Text {
				id: tipText
				anchors.centerIn: parent
				text: tipWindow.text
				color: Theme.fg
				font.family: Theme.font
				font.pixelSize: 13
			}
		}
	}

	TrayMenu {
		id: trayMenu

		anchor.window: bar
		anchor.rect.x: island.x + island.width + 6
		anchor.rect.y: anchorItem !== null
			? Math.max(0, Math.min(bar.height - implicitHeight,
				anchorItem.mapToItem(hotZone, 0, anchorItem.height / 2).y - implicitHeight / 2))
			: 0
	}

	function owns(item) {
		for (let p = item; p; p = p.parent) {
			if (p === island)
				return true;
		}
		return false;
	}
}
