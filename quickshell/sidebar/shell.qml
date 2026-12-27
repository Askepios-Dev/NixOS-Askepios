import Quickshell
import Quickshell.Io
import QtQuick

// Barras laterales Tayama (estilo ArchEclipse, plano y con la paleta del rice)
//
//   Derecha  (imagen, reproductor, calendario, recursos):
//       qs -c sidebar ipc call sidebar toggle        (SUPER + R)
//       qs -c sidebar ipc call sidebar setPost 12345
//   Izquierda (explorador de Danbooru / Safebooru):
//       qs -c sidebar ipc call booru toggle          (SUPER + B)
//       qs -c sidebar ipc call booru search "blue_hair"
//
// Cada barra reserva su propio espacio: las ventanas se acomodan a su lado.
ShellRoot {
    id: shell

    property bool rightOpen: false
    property bool leftOpen: false
    property int rightWidth: 300
    property int leftWidth: 400
    property var favIds: []

    readonly property int minWidth: 260
    readonly property int maxWidth: 560
    readonly property int step: 40
    readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/tayama-sidebar"

    function clampWidth(w) {
        return Math.max(minWidth, Math.min(maxWidth, Math.round(w / 10) * 10))
    }

    function setRight(w) {
        rightWidth = clampWidth(w)
        widthTimer.restart()
    }

    function setLeft(w) {
        leftWidth = clampWidth(w)
        widthTimer.restart()
    }

    function toggleFav(id) {
        var list = favIds.slice()
        var i = list.indexOf(id)
        if (i >= 0)
            list.splice(i, 1)
        else
            list.push(id)
        favIds = list
        favTimer.restart()
    }

    // Colores y tipografía (Pal.qml)
    Pal { id: theme }

    // ---------- persistencia (anchos y favoritos) ----------
    Timer {
        id: widthTimer
        interval: 400
        onTriggered: {
            saveWidths.command = ["sh", "-c", 'mkdir -p "$3" && printf "%s\\n%s\\n" "$1" "$2" > "$3/widths"',
                                  "sh", String(shell.rightWidth), String(shell.leftWidth), shell.stateDir]
            saveWidths.running = true
        }
    }

    Timer {
        id: favTimer
        interval: 300
        onTriggered: {
            saveFavs.command = ["sh", "-c",
                                'dir="$1"; shift; mkdir -p "$dir"; printf "%s\\n" "$@" > "$dir/favorites"',
                                "sh", shell.stateDir].concat(shell.favIds)
            saveFavs.running = true
        }
    }

    Process {
        id: saveWidths
    }

    Process {
        id: saveFavs
    }

    Process {
        id: readWidths
        command: ["sh", "-c", 'cat "$1/widths" 2>/dev/null', "sh", shell.stateDir]
        stdout: StdioCollector {
            onStreamFinished: {
                var l = text.trim().split("\n")
                var r = parseInt(l[0])
                var le = parseInt(l[1])
                if (!isNaN(r))
                    shell.rightWidth = shell.clampWidth(r)
                if (!isNaN(le))
                    shell.leftWidth = shell.clampWidth(le)
            }
        }
    }

    Process {
        id: readFavs
        command: ["sh", "-c", 'cat "$1/favorites" 2>/dev/null', "sh", shell.stateDir]
        stdout: StdioCollector {
            onStreamFinished: {
                shell.favIds = text.split("\n").map(function (s) { return s.trim() })
                                   .filter(function (s) { return /^\d+$/.test(s) })
            }
        }
    }

    Component.onCompleted: {
        readWidths.running = true
        readFavs.running = true
    }

    // ---------- control desde fuera ----------
    IpcHandler {
        target: "sidebar"

        function toggle(): void { shell.rightOpen = !shell.rightOpen }
        function show(): void { shell.rightOpen = true }
        function hide(): void { shell.rightOpen = false }
        function setPost(id: string): void {
            shell.rightOpen = true
            rightPanel.loadPost(id)
        }
    }

    IpcHandler {
        target: "booru"

        function toggle(): void { shell.leftOpen = !shell.leftOpen }
        function show(): void { shell.leftOpen = true }
        function hide(): void { shell.leftOpen = false }
        function search(tags: string): void {
            shell.leftOpen = true
            leftPanel.search(tags)
        }
    }

    // ---------- barra derecha ----------
    PanelWindow {
        id: rightWin

        visible: shell.rightOpen
        anchors {
            top: true
            right: true
            bottom: true
        }
        implicitWidth: shell.rightWidth
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: shell.rightWidth
        color: "transparent"
        focusable: true

        PanelFrame {
            anchors.fill: parent
            pal: theme
            rightSide: true
            onEscapePressed: shell.rightOpen = false

            RightPanel {
                id: rightPanel
                anchors.fill: parent
                pal: theme
                active: shell.rightOpen
                favIds: shell.favIds
                canWiden: shell.rightWidth < shell.maxWidth
                canNarrow: shell.rightWidth > shell.minWidth
                onWiden: shell.setRight(shell.rightWidth + shell.step)
                onNarrow: shell.setRight(shell.rightWidth - shell.step)
                onCloseRequested: shell.rightOpen = false
                onFavToggled: (id) => shell.toggleFav(id)
            }
        }
    }

    // ---------- barra izquierda ----------
    PanelWindow {
        id: leftWin

        visible: shell.leftOpen
        anchors {
            top: true
            left: true
            bottom: true
        }
        implicitWidth: shell.leftWidth
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: shell.leftWidth
        color: "transparent"
        focusable: true

        PanelFrame {
            anchors.fill: parent
            pal: theme
            rightSide: false
            onEscapePressed: shell.leftOpen = false

            LeftPanel {
                id: leftPanel
                anchors.fill: parent
                pal: theme
                active: shell.leftOpen
                favIds: shell.favIds
                currentId: rightPanel.currentId
                onFavToggled: (id) => shell.toggleFav(id)
                canWiden: shell.leftWidth < shell.maxWidth
                canNarrow: shell.leftWidth > shell.minWidth
                onWiden: shell.setLeft(shell.leftWidth + shell.step)
                onNarrow: shell.setLeft(shell.leftWidth - shell.step)
                onCloseRequested: shell.leftOpen = false
                onPicked: (id) => {
                    rightPanel.loadPost(id)
                    shell.rightOpen = true
                }
            }
        }
    }
}
