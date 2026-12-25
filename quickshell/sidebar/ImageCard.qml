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

    // Espacio extra que el panel le regala a la imagen para llenar la altura
    property real extra: 0

    readonly property real inputH: 36
    readonly property real imgBase: Math.round((width - 24) * 1.0)
    readonly property real maxExtra: Math.round((width - 24) * 0.9)
    // Altura sin el extra (se calcula aparte para no crear bucles)
    readonly property real baseHeight: 24 + titleText.implicitHeight + imgBase + 18 + inputH + 3 * 10

    implicitHeight: col.implicitHeight + 24
    radius: 0
    color: pal.bgAlt
    border.color: pal.line
    border.width: 1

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

    Component.onCompleted: readProc.running = true

    // ---------- interfaz ----------

    Column {
        id: col
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 10

        Text {
            id: titleText
            text: "IMAGEN"
            color: root.pal.fgDim
            font.family: root.pal.fontFamily
            font.pixelSize: 13
            font.bold: true
            font.letterSpacing: 2
        }

        Rectangle {
            id: imgArea
            width: parent.width
            height: root.imgBase + Math.max(0, root.extra)
            radius: 0
            color: root.pal.bg
            border.color: root.pal.line
            border.width: 1
            clip: true

            Image {
                id: img
                anchors.fill: parent
                anchors.margins: 1
                source: root.imagePath !== "" ? "file://" + root.imagePath : ""
                fillMode: Image.PreserveAspectCrop
                verticalAlignment: Image.AlignTop
                asynchronous: true
                smooth: true
                mipmap: true
                sourceSize.width: 900
            }

            Text {
                anchors.centerIn: parent
                width: parent.width - 40
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                visible: img.status !== Image.Ready
                text: root.imagePath === ""
                      ? "Sin imagen todavía.\nEscribe un ID de Danbooru abajo."
                      : (img.status === Image.Loading ? "Cargando…" : "No se pudo leer la imagen guardada.")
                color: root.pal.fgDim
                font.family: root.pal.fontFamily
                font.pixelSize: 14
            }

            MouseArea {
                anchors.fill: parent
                enabled: root.postId !== ""
                cursorShape: Qt.PointingHandCursor
                onClicked: Quickshell.execDetached(["xdg-open", "https://danbooru.donmai.us/posts/" + root.postId])
            }
        }

        Text {
            width: parent.width
            height: 18
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            text: root.status !== ""
                  ? root.status
                  : (root.postId !== "" ? "#" + root.postId + (root.artist !== "" ? "  ·  " + root.artist : "") : "")
            color: root.status !== "" && !root.busy ? root.pal.error : root.pal.fg
            font.family: root.pal.fontFamily
            font.pixelSize: 14
        }

        Row {
            width: parent.width
            height: root.inputH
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
