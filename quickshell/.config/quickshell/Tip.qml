pragma Singleton

// The item whose tooltip is showing. Each bar draws the popup only when the
// item belongs to it.
import QtQuick
import Quickshell

Singleton {
	property Item target: null

	function show(item) {
		target = item;
	}

	function hide(item) {
		if (target === item)
			target = null;
	}
}
