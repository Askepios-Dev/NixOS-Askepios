import QtQuick

// Marco común de los paneles: fondo, borde del lado interior y transparencia
// aplicada a todo el panel a la vez (igual que las ventanas de Hyprland).
Item {
    id: root

    required property var pal
    property bool rightSide: true
    default property alias content: holder.data
    signal escapePressed()

    focus: true
    opacity: pal.panelOpacity
    layer.enabled: true
    Keys.onEscapePressed: root.escapePressed()

    Rectangle {
        anchors.fill: parent
        color: root.pal.bg
    }

    Item {
        id: holder
        anchors.fill: parent
    }

    // Borde del lado que da al escritorio
    Rectangle {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: root.rightSide ? parent.left : undefined
        anchors.right: root.rightSide ? undefined : parent.right
        width: 1
        color: root.pal.line
    }
}
