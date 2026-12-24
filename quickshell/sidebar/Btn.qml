import QtQuick

// Botón plano: sin redondeo, borde de 1px, invierte colores al presionar.
Rectangle {
    id: root

    required property var pal
    property string label: ""
    signal clicked()

    implicitWidth: txt.implicitWidth + 24
    implicitHeight: 30
    radius: 0
    opacity: enabled ? 1.0 : 0.4
    color: ma.pressed ? pal.fg : (ma.containsMouse ? pal.bgHi : pal.bg)
    border.color: pal.line
    border.width: 1

    Text {
        id: txt
        anchors.centerIn: parent
        text: root.label
        color: ma.pressed ? root.pal.bg : root.pal.fg
        font.family: root.pal.fontFamily
        font.pixelSize: 13
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
