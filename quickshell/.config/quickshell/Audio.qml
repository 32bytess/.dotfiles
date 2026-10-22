import QtQuick
import Quickshell.Services.Pipewire

// Volume icon (leader) with a vertical slider in the drawer.
Drawer {
	id: root

	readonly property PwNode sink: Pipewire.defaultAudioSink
	readonly property bool ready: sink !== null && sink.audio !== null
	readonly property real volume: ready ? sink.audio.volume : 0
	readonly property bool muted: ready && sink.audio.muted

	function setVolume(v) {
		if (ready)
			sink.audio.volume = Math.max(0, Math.min(1, v));
	}

	PwObjectTracker {
		objects: root.sink !== null ? [root.sink] : []
	}

	leader: BarIcon {
		icon: root.muted ? "\u{f075f}"
			: root.volume < 0.34 ? "\u{f057f}"
			: root.volume < 0.67 ? "\u{f0580}"
			: "\u{f057e}"
		color: root.muted ? Theme.muted : Theme.accent
		label: root.muted ? "mute" : Math.round(root.volume * 100) + "%"
		tooltip: root.muted ? "Muted" : Math.round(root.volume * 100) + "%"
		onClicked: button => {
			if (button === Qt.RightButton) {
				if (root.ready)
					root.sink.audio.muted = !root.sink.audio.muted;
			} else {
				BarState.run("pavucontrol");
			}
		}
		onScrolled: steps => root.setVolume(root.volume + 0.05 * steps)
	}

	Item {
		width: Theme.barWidth
		height: 96

		Rectangle {
			id: track
			anchors.horizontalCenter: parent.horizontalCenter
			y: 8
			width: 4
			height: parent.height - 16
			radius: 2
			color: Theme.muted

			Rectangle {
				anchors.bottom: parent.bottom
				width: parent.width
				height: parent.height * root.volume
				radius: 2
				color: root.muted ? Theme.muted : Theme.accent

				Behavior on height { NumberAnimation { duration: 90 } }
			}
		}

		MouseArea {
			anchors.fill: parent
			cursorShape: Qt.PointingHandCursor
			function set(y) {
				root.setVolume(1 - (y - track.y) / track.height);
			}
			onPressed: event => set(event.y)
			onPositionChanged: event => set(event.y)
			onWheel: event => root.setVolume(root.volume + 0.05 * Math.round(event.angleDelta.y / 120))
		}
	}
}
