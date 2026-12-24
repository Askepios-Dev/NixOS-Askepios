import QtQuick

// Línea de recurso: etiqueta a la izquierda, valor a la derecha y barra plana debajo.
Item {
    id: root

    required property var pal
    property string label: ""
    property string value: ""
    property real frac: 0

    implicitHeight: 34

    Text {
        anchors.left: parent.left
        anchors.top: parent.top
        text: root.label
        color: root.pal.fgDim
        font.family: root.pal.fontFamily
        font.pixelSize: 13
    }

    Text {
        anchors.right: parent.right
        anchors.top: parent.top
        text: root.value
        color: root.pal.fg
        font.family: root.pal.fontFamily
        font.pixelSize: 13
    }

    Rectangle {
        id: track
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 6
        color: root.pal.bg
        border.color: root.pal.line
        border.width: 1

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: 1
            width: Math.max(0, (track.width - 2) * Math.min(1, Math.max(0, root.frac)))
            color: root.frac > 0.85 ? root.pal.error : root.pal.fg

            Behavior on width {
                NumberAnimation { duration: 120 }
            }
        }
    }
}
