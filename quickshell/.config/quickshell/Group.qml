import QtQuick

// A rounded card that groups related bar modules.
Rectangle {
	default property alias content: column.data

	implicitWidth: 44
	implicitHeight: column.implicitHeight + 8
	radius: 12
	color: Qt.alpha(Theme.surface, 0.55)

	Column {
		id: column
		y: 4
		width: parent.width
	}
}
