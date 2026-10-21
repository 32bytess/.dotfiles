pragma Singleton

// Notification daemon (replaces swaync under Hyprland) and the state the
// popups, the control center and the bar icon share.
//   qs ipc call notifs toggle      open/close the control center (Super+N)
//   qs ipc call notifs toggleDnd
//   qs ipc call notifs clear
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
	id: root

	property bool dnd: false
	property bool centerOpen: false

	// Everything not yet dismissed, oldest first.
	readonly property var history: server.trackedNotifications.values
	readonly property int count: history.length

	// Popups are a ListModel of ids (not the array above) so the ListView can
	// animate single inserts and removals.
	property ListModel popups: ListModel {}
	property var byId: ({})

	// Popups and the control center open on the focused monitor.
	readonly property ShellScreen screen: Quickshell.screens.find(
		s => Hyprland.focusedMonitor !== null && s.name === Hyprland.focusedMonitor.name) ?? Quickshell.screens[0]

	NotificationServer {
		id: server

		keepOnReload: true
		actionsSupported: true
		bodyMarkupSupported: true
		bodyHyperlinksSupported: true
		imageSupported: true
		persistenceSupported: true

		onNotification: n => {
			n.tracked = true;
			root.byId[n.id] = n;
			n.closed.connect(() => {
				root.dropPopup(n.id);
				delete root.byId[n.id];
			});
			if (!root.dnd && !root.centerOpen)
				root.popups.insert(0, { nid: n.id });
		}
	}

	function dropPopup(id) {
		for (let i = 0; i < popups.count; i++) {
			if (popups.get(i).nid === id) {
				popups.remove(i);
				return;
			}
		}
	}

	function clearAll() {
		popups.clear();
		for (const n of history.slice())
			n.dismiss();
	}

	// Seconds the popup stays up: the sender's timeout when it gives one
	// (spec says ms; some Quickshell versions already convert to seconds),
	// never for critical, else 5.
	function timeout(n) {
		if (n.urgency === NotificationUrgency.Critical)
			return 0;
		const t = n.expireTimeout;
		if (t > 0)
			return t > 100 ? t / 1000 : t;
		return 5;
	}

	// Click on a notification: run its default action if it has one.
	function activate(n) {
		const def = n.actions.find(a => a.identifier === "default");
		if (def)
			def.invoke();
		else
			n.dismiss();
	}

	function iconFor(n) {
		if (!n)
			return "";
		if (n.image)
			return n.image;
		const icon = n.appIcon;
		if (!icon)
			return "";
		if (icon.startsWith("/"))
			return "file://" + icon;
		if (icon.includes("://"))
			return icon;
		return Quickshell.iconPath(icon, true);
	}

	onCenterOpenChanged: if (centerOpen) popups.clear()

	IpcHandler {
		target: "notifs"

		function toggle(): void {
			root.centerOpen = !root.centerOpen;
		}

		function toggleDnd(): void {
			root.dnd = !root.dnd;
		}

		function clear(): void {
			root.clearAll();
		}
	}
}
