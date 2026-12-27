import QtQuick

// Botón de icono cuadrado y plano (carril lateral). Activo = colores invertidos.
// Con `tip` muestra una etiqueta al mantener el cursor encima.
Rectangle {
    id: root

    required property var pal
    property string icon: ""
    property string tip: ""
    property string tipSide: "right"
    property bool active: false
    property color iconColor: pal.fg
    property bool tipOn: false
    signal clicked()

    implicitWidth: 36
    implicitHeight: 36
    radius: 0
    opacity: enabled ? 1.0 : 0.35
    color: active ? pal.fg : (ma.containsMouse ? pal.bgHi : "transparent")

    Behavior on color {
        ColorAnimation { duration: 90 }
    }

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
        onContainsMouseChanged: {
            if (containsMouse && root.tip !== "") {
                tipTimer.restart()
            } else {
                tipTimer.stop()
                root.tipOn = false
            }
        }
    }

    Timer {
        id: tipTimer
        interval: 350
        onTriggered: root.tipOn = true
    }

    Rectangle {
        visible: root.tipOn
        z: 100
        anchors.verticalCenter: parent.verticalCenter
        x: root.tipSide === "left" ? -width - 8 : root.width + 8
        width: tipText.implicitWidth + 20
        height: 28
        radius: 0
        color: root.pal.bg
        border.color: root.pal.line
        border.width: 1

        Text {
            id: tipText
            anchors.centerIn: parent
            text: root.tip
            color: root.pal.fgHi
            font.family: root.pal.fontFamily
            font.pixelSize: 13
        }
    }
}
