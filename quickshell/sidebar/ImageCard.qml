import QtQuick
import Quickshell
import Quickshell.Io

// Visor de imágenes de Danbooru.
// - Escribes el ID (o pegas el enlace del post) y se descarga a ~/.local/state/tayama-sidebar
// - La última imagen queda guardada en disco, así que sigue ahí después de apagar el equipo.
// - Desde fuera se puede cambiar con: qs -c sidebar ipc call sidebar setPost 12345
Rectangle {
    id: root

    required property var pal
    required property bool active

    readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/tayama-sidebar"
    readonly property string userAgent: "tayama-sidebar/1.0"

    property string postId: ""
    property string artist: ""
    property string imagePath: ""
    property string status: ""
    property bool busy: false

    property string pendingId: ""
    property string pendingArtist: ""

    // Favoritos (los guarda el panel principal)
    property var favIds: []
    readonly property bool isFav: postId !== "" && favIds.indexOf(postId) >= 0
    signal favToggled(string id)

    // La altura sale de la proporción de la imagen (no se recorta nada)
    property real maxHeight: 100000
    property real lastRatio: 1.2

    // El cuadro de Danbooru aparece solo al pasar el cursor
    readonly property bool wantOverlay: hover.hovered || ovMouse.containsMouse || input.activeFocus
                                        || busy || status !== "" || imagePath === ""
    property bool overlayShown: false
    onWantOverlayChanged: {
        if (wantOverlay) {
            hideTimer.stop()
            overlayShown = true
        } else {
            hideTimer.restart()
        }
    }

    onStatusChanged: if (status !== "" && !busy) statusTimer.restart()

    implicitHeight: Math.min(maxHeight, Math.max(120, Math.round(width * lastRatio)))
    radius: 0
    color: pal.cardBg
    border.color: pal.line
    border.width: 1

    Timer {
        id: hideTimer
        interval: 350
        onTriggered: root.overlayShown = false
    }

    Timer {
        id: statusTimer
        interval: 5000
        onTriggered: if (!root.busy) root.status = ""
    }

    // ---------- lógica ----------

    function parseId(raw) {
        var t = String(raw).trim()
        var m = t.match(/posts\/(\d+)/) || t.match(/[?&]id=(\d+)/) || t.match(/^#?(\d+)$/)
        return m ? m[1] : ""
    }

    function fail(msg) {
        busy = false
        status = msg
    }

    function loadPost(raw) {
        var id = parseId(raw)
        if (id === "") {
            status = "Escribe un ID o pega el enlace del post"
            return
        }
        if (busy)
            return
        busy = true
        pendingId = id
        status = "Buscando post " + id + "…"
        fetchProc.command = ["sh", "-c",
                             'curl -sS -m 20 -A "$2" -H "Accept: application/json" -w "\\n%{http_code}" "$1" 2>&1',
                             "sh", "https://danbooru.donmai.us/posts/" + id + ".json", userAgent]
        fetchProc.running = true
    }

    function onPost(raw) {
        // La última línea es el código HTTP; lo anterior es el cuerpo (o el error de curl)
        var lines = String(raw).replace(/\s+$/, "").split("\n")
        var code = lines.pop()
        var body = lines.join("\n")
        console.log("[sidebar] danbooru http=" + code + " body=" + body.slice(0, 300))

        if (!/^\d{3}$/.test(code) || code === "000") {
            fail("Sin conexión: " + (String(raw).trim().split("\n")[0] || "curl no respondió").slice(0, 80))
            return
        }
        var p
        try {
            p = JSON.parse(body)
        } catch (e) {
            fail("Danbooru respondió HTTP " + code + " (no es JSON)")
            return
        }
        if (!p || p.success === false || !p.id) {
            fail(p && p.message ? p.message : "Post no encontrado (HTTP " + code + ")")
            return
        }
        var url = p.large_file_url || p.file_url || p.preview_file_url || ""
        if (/\.(mp4|webm|zip)(\?|$)/i.test(url))
            url = p.preview_file_url || ""
        if (url === "") {
            fail("Este post no tiene imagen disponible")
            return
        }
        pendingArtist = (p.tag_string_artist || "").split(" ")[0].replace(/_/g, " ")
        status = "Descargando…"
        var script = 'mkdir -p "$3" && curl -sfL -m 90 -A "$4" "$1" -o "$3/.dl" '
                   + '&& mv -f "$3/.dl" "$3/current-$2" '
                   + '&& ls "$3" | grep "^current-" | grep -v "^current-$2$" '
                   + '| while read f; do rm -f "$3/$f"; done'
        dlProc.command = ["sh", "-c", script, "sh", url, pendingId, stateDir, userAgent]
        dlProc.running = true
    }

    function finishLoad() {
        postId = pendingId
        artist = pendingArtist
        imagePath = stateDir + "/current-" + postId
        status = ""
        busy = false
        saveProc.command = ["sh", "-c", 'printf "%s\\n%s\\n" "$1" "$2" > "$3/post"',
                            "sh", postId, artist, stateDir]
        saveProc.running = true
    }

    Process {
        id: fetchProc
        stdout: StdioCollector {
            onStreamFinished: root.onPost(text)
        }
    }

    Process {
        id: dlProc
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0)
                root.finishLoad()
            else
                root.fail("No se pudo descargar la imagen")
        }
    }

    Process {
        id: saveProc
    }

    // Recupera la última imagen al iniciar sesión
    Process {
        id: readProc
        command: ["sh", "-c", 'cat "$1/post" 2>/dev/null', "sh", root.stateDir]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = text.split("\n")
                if (lines[0]) {
                    root.postId = lines[0]
                    root.artist = lines[1] || ""
                    root.imagePath = root.stateDir + "/current-" + lines[0]
                }
            }
        }
    }

    // ---------- interfaz ----------

    Item {
        id: area
        anchors.fill: parent
        clip: true

        HoverHandler {
            id: hover
        }

        Image {
            id: img
            anchors.fill: parent
            anchors.margins: 1
            source: root.imagePath !== "" ? "file://" + root.imagePath : ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            smooth: true
            mipmap: true
            sourceSize.width: 1100
            onStatusChanged: {
                if (status === Image.Ready && implicitWidth > 0)
                    root.lastRatio = implicitHeight / implicitWidth
            }
        }

        Text {
            anchors.centerIn: parent
            width: parent.width - 40
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            visible: img.status !== Image.Ready
            text: root.imagePath === ""
                  ? "Sin imagen todavía"
                  : (img.status === Image.Loading ? "Cargando…" : "No se pudo leer la imagen guardada")
            color: root.pal.fgDim
            font.family: root.pal.fontFamily
            font.pixelSize: 14
        }

        // Clic en la imagen: abre el post en el navegador
        MouseArea {
            anchors.fill: parent
            enabled: root.postId !== ""
            cursorShape: Qt.PointingHandCursor
            onClicked: Quickshell.execDetached(["xdg-open", "https://danbooru.donmai.us/posts/" + root.postId])
        }

        // Cuadro de búsqueda: solo visible al pasar el cursor
        Rectangle {
            id: overlay
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: ovCol.implicitHeight + 16
            radius: 0
            color: Qt.rgba(root.pal.bg.r, root.pal.bg.g, root.pal.bg.b, 0.92)
            border.color: root.pal.line
            border.width: 1
            opacity: root.overlayShown ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                NumberAnimation { duration: 120 }
            }

            // Evita que los clics del cuadro lleguen a la imagen
            MouseArea {
                id: ovMouse
                anchors.fill: parent
                hoverEnabled: true
            }

            Column {
                id: ovCol
                x: 8
                y: 8
                width: parent.width - 16
                spacing: 6

                Item {
                    width: parent.width
                    height: 28

                    Text {
                        anchors.left: parent.left
                        anchors.right: heart.left
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        text: root.status !== ""
                              ? root.status
                              : (root.postId !== "" ? "#" + root.postId + (root.artist !== "" ? "  ·  " + root.artist : "") : "")
                        color: root.status !== "" && !root.busy ? root.pal.error : root.pal.fg
                        font.family: root.pal.fontFamily
                        font.pixelSize: 14
                    }

                    IconBtn {
                        id: heart
                        pal: root.pal
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 30
                        height: 28
                        visible: root.postId !== ""
                        icon: root.isFav ? "\uF004" : "\uF08A"
                        iconColor: root.isFav ? root.pal.error : root.pal.fg
                        onClicked: root.favToggled(root.postId)
                    }
                }

                Row {
                    width: parent.width
                    height: 36
                    spacing: 8

                    Rectangle {
                        width: parent.width - goBtn.width - parent.spacing
                        height: parent.height
                        radius: 0
                        color: root.pal.bg
                        border.color: input.activeFocus ? root.pal.fg : root.pal.line
                        border.width: 1

                        TextInput {
                            id: input
                            anchors.fill: parent
                            anchors.margins: 8
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true
                            selectByMouse: true
                            color: root.pal.fg
                            selectionColor: root.pal.fg
                            selectedTextColor: root.pal.bg
                            font.family: root.pal.fontFamily
                            font.pixelSize: 14
                            onAccepted: root.loadPost(text)
                        }

                        Text {
                            anchors.fill: parent
                            anchors.margins: 8
                            verticalAlignment: Text.AlignVCenter
                            visible: input.text === ""
                            text: "ID o enlace de Danbooru"
                            color: root.pal.fgDim
                            font.family: root.pal.fontFamily
                            font.pixelSize: 14
                        }
                    }

                    Btn {
                        id: goBtn
                        pal: root.pal
                        height: parent.height
                        label: root.busy ? "…" : "Cargar"
                        enabled: !root.busy
                        onClicked: root.loadPost(input.text)
                    }
                }
            }
        }
    }

    Component.onCompleted: {
        readProc.running = true
        overlayShown = wantOverlay
    }
}
