import QtQuick

// Botón plano: sin redondeo, borde de 1px, invierte colores al presionar.
Rectangle {
    id: root

    required property var pal
    property string label: ""
    property bool active: false
    signal clicked()

    implicitWidth: txt.implicitWidth + 24
    implicitHeight: 32
    radius: 0
    opacity: enabled ? 1.0 : 0.4
    color: (ma.pressed || active) ? pal.fg : (ma.containsMouse ? pal.bgHi : pal.bg)
    border.color: pal.line
    border.width: 1

    Behavior on color {
        ColorAnimation { duration: 90 }
    }

    Text {
        id: txt
        anchors.centerIn: parent
        text: root.label
        color: (ma.pressed || root.active) ? root.pal.bg : root.pal.fg
        font.family: root.pal.fontFamily
        font.pixelSize: 14
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
