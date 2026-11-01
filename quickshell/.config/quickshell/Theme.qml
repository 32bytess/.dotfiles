pragma Singleton

// Palette from wallust's colors.json template. The file is watched, so a new
// wallpaper or theme recolors the bar without theme-reload signalling it.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
	id: root

	// Same roles as waybar's colors.css.
	property color bg: "#0E0F0F"
	property color fg: "#F8F7F8"
	property color surface: "#393A3A"
	property color muted: "#A6A5A6"
	property color accent: "#258B80"
	property color warning: "#827C5A"
	property color error: "#56837F"
	property color ok: "#7E7A82"
	property color info: "#B0AFB1"

	readonly property string font: "JetBrainsMono Nerd Font"

	// Bar width (open and collapsed alike) and the hover pill inside it.
	readonly property int barWidth: 20
	readonly property int pillWidth: 18

	Behavior on bg { ColorAnimation { duration: 400 } }
	Behavior on fg { ColorAnimation { duration: 400 } }
	Behavior on surface { ColorAnimation { duration: 400 } }
	Behavior on muted { ColorAnimation { duration: 400 } }
	Behavior on accent { ColorAnimation { duration: 400 } }
	Behavior on warning { ColorAnimation { duration: 400 } }
	Behavior on error { ColorAnimation { duration: 400 } }
	Behavior on ok { ColorAnimation { duration: 400 } }
	Behavior on info { ColorAnimation { duration: 400 } }

	FileView {
		path: Quickshell.env("HOME") + "/.cache/wallust/current.json"
		watchChanges: true
		onFileChanged: reload()
		onLoaded: root.apply(text())
	}

	function apply(json) {
		let c;
		try {
			c = JSON.parse(json);
		} catch (e) {
			return; // caught wallust mid-write; the next change event retries
		}
		bg = c.background;
		fg = c.foreground;
		surface = c.color0;
		muted = c.color8;
		accent = c.color4;
		warning = c.color3;
		error = c.color1;
		ok = c.color2;
		info = c.color6;
	}
}
