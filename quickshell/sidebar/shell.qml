import Quickshell
import Quickshell.Io
import QtQuick

// Panel lateral derecho (Tayama).
//   Abrir/cerrar:   qs -c sidebar ipc call sidebar toggle      (SUPER + R)
//   Cambiar imagen: qs -c sidebar ipc call sidebar setPost 12345
//   Ancho:          botones - / + del encabezado (se recuerda entre sesiones)
//
// El panel reserva su propio espacio a la derecha: las ventanas se acomodan
// a su lado en lugar de quedar tapadas.
ShellRoot {
    id: shell

    property bool open: false
    property int panelWidth: 280

    readonly property int minWidth: 240
    readonly property int maxWidth: 560
    readonly property int step: 40
    readonly property int gap: 8
    readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/tayama-sidebar"

    function clampWidth(w) {
        return Math.max(minWidth, Math.min(maxWidth, Math.round(w / 10) * 10))
    }

    function setWidth(w) {
        panelWidth = clampWidth(w)
        saveTimer.restart()
    }

    // Colores y tipografía (Pal.qml)
    Pal { id: theme }

    // Guarda el ancho un momento después del último clic
    Timer {
        id: saveTimer
        interval: 400
        onTriggered: {
            saveWidth.command = ["sh", "-c", 'mkdir -p "$2" && printf "%s" "$1" > "$2/width"',
                                 "sh", String(shell.panelWidth), shell.stateDir]
            saveWidth.running = true
        }
    }

    Process {
        id: saveWidth
    }

    Process {
        id: readWidth
        command: ["sh", "-c", 'cat "$1/width" 2>/dev/null', "sh", shell.stateDir]
        stdout: StdioCollector {
            onStreamFinished: {
                var w = parseInt(text)
                if (!isNaN(w))
                    shell.panelWidth = shell.clampWidth(w)
            }
        }
    }

    Component.onCompleted: readWidth.running = true

    IpcHandler {
        target: "sidebar"

        function toggle(): void { shell.open = !shell.open }
        function show(): void { shell.open = true }
        function hide(): void { shell.open = false }
        function setPost(id: string): void {
            shell.open = true
            images.loadPost(id)
        }
    }

    PanelWindow {
        id: win

        visible: shell.open
        anchors {
            top: true
            right: true
            bottom: true
        }
        implicitWidth: shell.panelWidth

        // Reserva el espacio: las ventanas se ajustan a su lado
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: shell.panelWidth

        // La transparencia se aplica a todo el panel a la vez (como en las ventanas)
        color: "transparent"
        focusable: true

        Item {
            id: root
            anchors.fill: parent
            focus: true
            opacity: theme.panelOpacity
            layer.enabled: true
            Keys.onEscapePressed: shell.open = false

            Rectangle {
                anchors.fill: parent
                color: theme.bg
            }

            // ---------- encabezado fijo ----------
            Item {
                id: header
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 38

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "PANEL"
                    color: theme.fgDim
                    font.family: theme.fontFamily
                    font.pixelSize: 13
                    font.bold: true
                    font.letterSpacing: 2
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Btn {
                        pal: theme
                        width: 30
                        height: 26
                        label: "-"
                        enabled: shell.panelWidth > shell.minWidth
                        onClicked: shell.setWidth(shell.panelWidth - shell.step)
                    }

                    Text {
                        width: 48
                        height: 26
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: shell.panelWidth
                        color: theme.fg
                        font.family: theme.fontFamily
                        font.pixelSize: 13
                    }

                    Btn {
                        pal: theme
                        width: 30
                        height: 26
                        label: "+"
                        enabled: shell.panelWidth < shell.maxWidth
                        onClicked: shell.setWidth(shell.panelWidth + shell.step)
                    }

                    Btn {
                        pal: theme
                        width: 30
                        height: 26
                        label: "×"
                        onClicked: shell.open = false
                    }
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: theme.line
                }
            }

            // Borde izquierdo
            Rectangle {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                width: 1
                color: theme.line
            }

            // ---------- contenido ----------
            Item {
                id: viewport
                anchors.top: header.bottom
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                clip: true

                Flickable {
                    id: flick
                    anchors.fill: parent
                    anchors.leftMargin: 9
                    anchors.rightMargin: 9
                    anchors.topMargin: 8
                    anchors.bottomMargin: 8
                    contentWidth: width
                    contentHeight: col.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    flickableDirection: Flickable.VerticalFlick

                    // Altura que sobra cuando las tarjetas no llenan el panel
                    readonly property real spare: Math.max(0, height
                        - (images.baseHeight + media.implicitHeight
                           + cal.implicitHeight + res.implicitHeight)
                        - 3 * shell.gap - 2)
                    // La imagen se estira primero; si ya no puede, el resto va entre tarjetas
                    readonly property real imageExtra: Math.min(spare, images.maxExtra)
                    readonly property real leftover: spare - imageExtra

                    Column {
                        id: col
                        width: flick.width
                        spacing: shell.gap + flick.leftover / 3

                        ImageCard {
                            id: images
                            width: col.width
                            pal: theme
                            active: shell.open
                            extra: flick.imageExtra
                        }
                        MediaCard {
                            id: media
                            width: col.width
                            pal: theme
                            active: shell.open
                        }
                        CalendarCard {
                            id: cal
                            width: col.width
                            pal: theme
                            active: shell.open
                        }
                        ResourcesCard {
                            id: res
                            width: col.width
                            pal: theme
                            active: shell.open
                        }
                    }
                }

                // Indicador de scroll
                Rectangle {
                    visible: flick.contentHeight > flick.height + 1
                    anchors.right: parent.right
                    anchors.rightMargin: 2
                    width: 3
                    y: flick.y + flick.visibleArea.yPosition * flick.height
                    height: Math.max(24, flick.visibleArea.heightRatio * flick.height)
                    color: theme.line
                }
            }
        }
    }
}
