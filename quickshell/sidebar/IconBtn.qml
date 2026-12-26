import QtQuick

// Botón de icono cuadrado y plano (carril lateral). Activo = colores invertidos.
Rectangle {
    id: root

    required property var pal
    property string icon: ""
    property bool active: false
    property color iconColor: pal.fg
    signal clicked()

    implicitWidth: 36
    implicitHeight: 36
    radius: 0
    opacity: enabled ? 1.0 : 0.35
    color: active ? pal.fg : (ma.containsMouse ? pal.bgHi : "transparent")

    Text {
        anchors.centerIn: parent
        text: root.icon
        color: root.active ? root.pal.bg : root.iconColor
        font.family: root.pal.fontFamily
        font.pixelSize: 17
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
