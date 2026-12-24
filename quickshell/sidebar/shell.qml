import Quickshell
import Quickshell.Io
import QtQuick

// Panel lateral derecho (Tayama).
//   Abrir/cerrar:   qs -c sidebar ipc call sidebar toggle      (SUPER + R)
//   Cambiar imagen: qs -c sidebar ipc call sidebar setPost 12345
//   Tamaño:         botones - / + del encabezado (se recuerda entre sesiones)
ShellRoot {
    id: shell

    property bool open: false
    property real zoom: 0.7

    readonly property int baseWidth: 436
    readonly property real minZoom: 0.5
    readonly property real maxZoom: 1.4
    readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/tayama-sidebar"

    function clampZoom(z) {
        return Math.max(minZoom, Math.min(maxZoom, Math.round(z * 10) / 10))
    }

    function setZoom(z) {
        zoom = clampZoom(z)
        saveTimer.restart()
    }

    // Colores y tipografía (Pal.qml)
    Pal { id: theme }

    // Guarda el tamaño un momento después del último clic
    Timer {
        id: saveTimer
        interval: 400
        onTriggered: {
            saveZoom.command = ["sh", "-c", 'mkdir -p "$2" && printf "%s" "$1" > "$2/zoom"',
                                "sh", String(shell.zoom), shell.stateDir]
            saveZoom.running = true
        }
    }

    Process {
        id: saveZoom
    }

    Process {
        id: readZoom
        command: ["sh", "-c", 'cat "$1/zoom" 2>/dev/null', "sh", shell.stateDir]
        stdout: StdioCollector {
            onStreamFinished: {
                var z = parseFloat(text)
                if (!isNaN(z))
                    shell.zoom = shell.clampZoom(z)
            }
        }
    }

    Component.onCompleted: readZoom.running = true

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
        margins {
            top: theme.barHeight
        }
        implicitWidth: Math.round(shell.baseWidth * shell.zoom)
        color: theme.bg
        exclusionMode: ExclusionMode.Ignore
        focusable: true

        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: shell.open = false

            // ---------- encabezado fijo (no se escala) ----------
            Item {
                id: header
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 34

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "PANEL"
                    color: theme.fgDim
                    font.family: theme.fontFamily
                    font.pixelSize: 12
                    font.letterSpacing: 2
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Btn {
                        pal: theme
                        width: 28
                        height: 24
                        label: "-"
                        enabled: shell.zoom > shell.minZoom + 0.01
                        onClicked: shell.setZoom(shell.zoom - 0.1)
                    }

                    Text {
                        width: 44
                        height: 24
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: Math.round(shell.zoom * 100) + "%"
                        color: theme.fg
                        font.family: theme.fontFamily
                        font.pixelSize: 12
                    }

                    Btn {
                        pal: theme
                        width: 28
                        height: 24
                        label: "+"
                        enabled: shell.zoom < shell.maxZoom - 0.01
                        onClicked: shell.setZoom(shell.zoom + 0.1)
                    }

                    Btn {
                        pal: theme
                        width: 28
                        height: 24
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

            // ---------- contenido, escalado según el tamaño ----------
            Item {
                id: viewport
                anchors.top: header.bottom
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                clip: true

                Item {
                    id: scaler
                    width: shell.baseWidth
                    height: viewport.height / shell.zoom
                    scale: shell.zoom
                    transformOrigin: Item.TopLeft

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

                        Column {
                            id: col
                            width: flick.width
                            spacing: 8

                            ImageCard {
                                id: images
                                width: col.width
                                pal: theme
                                active: shell.open
                            }
                            MediaCard {
                                width: col.width
                                pal: theme
                                active: shell.open
                            }
                            CalendarCard {
                                width: col.width
                                pal: theme
                                active: shell.open
                            }
                            ResourcesCard {
                                width: col.width
                                pal: theme
                                active: shell.open
                            }
                        }
                    }

                    // Indicador de scroll
                    Rectangle {
                        visible: flick.contentHeight > flick.height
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
}
