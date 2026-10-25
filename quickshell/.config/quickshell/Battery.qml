import QtQuick
import Quickshell.Services.UPower

// Hidden on machines without a laptop battery.
BarIcon {
	id: root

	readonly property UPowerDevice dev: UPower.displayDevice
	// Older Quickshell releases report 0-100, newer ones 0-1.
	readonly property real level: dev === null ? 0 : dev.percentage > 1 ? dev.percentage / 100 : dev.percentage
	readonly property bool charging: dev !== null && dev.state === UPowerDeviceState.Charging
	readonly property bool plugged: dev !== null
		&& (dev.state === UPowerDeviceState.FullyCharged || dev.state === UPowerDeviceState.PendingCharge)
	readonly property var icons: ["\u{f12a1}", "\u{f12a2}", "\u{f12a3}", "\u{f12a4}", "\u{f12a5}", "\u{f12a6}"]

	function duration(seconds) {
		const h = Math.floor(seconds / 3600);
		const m = Math.round(seconds % 3600 / 60);
		return h + "h " + m + "min";
	}

	present: dev !== null && dev.isLaptopBattery
	visible: present
	icon: charging ? "\u{f12a7}" : plugged ? "\u{f12a6}" : icons[Math.min(5, Math.floor(level * 6))]
	color: charging ? Theme.info
		: plugged ? Theme.fg
		: level <= 0.15 ? Theme.error
		: level <= 0.30 ? Theme.warning
		: Theme.accent
	label: Math.round(level * 100) + "%"
	blink: !charging && !plugged && level <= 0.15
	tooltip: dev === null ? ""
		: Math.round(level * 100) + "%"
			+ (charging && dev.timeToFull > 0 ? ", full in " + duration(dev.timeToFull)
				: !charging && !plugged && dev.timeToEmpty > 0 ? ", " + duration(dev.timeToEmpty) + " left"
				: "")
			+ (dev.changeRate > 0 ? ", " + dev.changeRate.toFixed(1) + "W" : "")
}
