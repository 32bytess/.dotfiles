import QtQuick

// Opens the control center; right click toggles do-not-disturb.
BarIcon {
	icon: Notifs.dnd ? "\u{f009b}" : "\u{f009a}"
	color: Notifs.dnd ? Theme.muted : Notifs.count > 0 ? Theme.warning : Theme.accent
	tooltip: Notifs.count + " notification" + (Notifs.count === 1 ? "" : "s") + (Notifs.dnd ? " · do not disturb" : "")

	onClicked: button => {
		if (button === Qt.RightButton)
			Notifs.dnd = !Notifs.dnd;
		else
			Notifs.centerOpen = !Notifs.centerOpen;
	}
}
