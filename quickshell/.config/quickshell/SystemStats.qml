import QtQuick
import Quickshell

// cpu, memory and temperature, always shown.
Column {
	id: root

	property real cpu: 0
	property var lastCpu: null
	property string load
	property real mem: 0
	property string memText
	property var temp: ({})

	function level(percent) {
		return percent >= 90 ? "critical" : percent >= 70 ? "warning" : "normal";
	}

	function tint(level) {
		return level === "critical" ? Theme.error : level === "warning" ? Theme.warning : Theme.accent;
	}

	function gib(kib) {
		return (kib / 1048576).toFixed(1);
	}

	width: Theme.barWidth

	BarIcon {
		icon: "\u{f035b}"
		color: root.tint(root.level(root.cpu))
		blink: root.level(root.cpu) === "critical"
		label: Math.round(root.cpu) + "%"
		tooltip: "CPU " + Math.round(root.cpu) + "%  ·  load " + root.load
		onClicked: BarState.run("kitty -e btop")
	}

	BarIcon {
		icon: "\u{f061a}"
		color: root.tint(root.level(root.mem))
		blink: root.level(root.mem) === "critical"
		label: Math.round(root.mem) + "%"
		tooltip: root.memText
	}

	BarIcon {
		icon: root.temp.text ?? ""
		visible: icon !== ""
		color: root.tint(root.temp.class ?? "normal")
		blink: root.temp.class === "critical"
		label: root.temp.percentage !== undefined ? root.temp.percentage + "°" : ""
		tooltip: root.temp.tooltip ?? ""
	}

	Poll {
		command: ["sh", "-c", "head -1 /proc/stat; cut -d' ' -f1 /proc/loadavg; grep -E '^(MemTotal|MemAvailable|SwapTotal|SwapFree):' /proc/meminfo"]
		interval: 5000
		onOutputChanged: {
			const lines = output.split("\n");
			const t = lines[0].split(/\s+/).slice(1).map(Number);
			const idle = t[3] + t[4];
			const total = t.reduce((a, b) => a + b, 0);
			if (root.lastCpu !== null && total > root.lastCpu.total)
				root.cpu = 100 * (1 - (idle - root.lastCpu.idle) / (total - root.lastCpu.total));
			root.lastCpu = { idle: idle, total: total };
			root.load = Number(lines[1]).toFixed(2);

			const m = {};
			for (const l of lines.slice(2)) {
				const [k, v] = l.split(/:\s+/);
				m[k] = parseInt(v);
			}
			const used = m.MemTotal - m.MemAvailable;
			root.mem = 100 * used / m.MemTotal;
			root.memText = "RAM " + root.gib(used) + "/" + root.gib(m.MemTotal) + " GiB (" + Math.round(root.mem) + "%)\n"
				+ "Swap " + root.gib(m.SwapTotal - m.SwapFree) + "/" + root.gib(m.SwapTotal) + " GiB";
		}
	}

	Poll {
		command: [Quickshell.env("HOME") + "/.local/bin/cpu-temp-waybar"]
		interval: 5000
		onOutputChanged: {
			try {
				root.temp = JSON.parse(output);
			} catch (e) {
				root.temp = {};
			}
		}
	}
}
