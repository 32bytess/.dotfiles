import QtQuick
import Quickshell.Services.Mpris

// The playing player, else the first one; hidden when there is none.
BarIcon {
	id: root

	readonly property var players: Mpris.players.values
	readonly property MprisPlayer player: players.find(p => p.isPlaying) ?? players[0] ?? null

	visible: player !== null
	icon: player === null ? ""
		: player.isPlaying ? "\u{f03e4}"
		: player.playbackState === MprisPlaybackState.Paused ? "\u{f040a}"
		: "\u{f04db}"
	color: player !== null && player.isPlaying ? Theme.accent : Theme.muted
	tooltip: player === null ? ""
		: player.identity + ": " + player.trackArtist + " — " + player.trackTitle

	onClicked: if (player !== null) player.togglePlaying()
	onScrolled: steps => {
		if (player === null)
			return;
		if (steps > 0)
			player.previous();
		else
			player.next();
	}
}
