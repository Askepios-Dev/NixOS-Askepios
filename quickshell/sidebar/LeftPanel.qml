import QtQuick
import Quickshell
import Quickshell.Io

// Barra izquierda: explorador de Danbooru / Safebooru con cuadrícula tipo mosaico.
// Un clic en una miniatura la manda al visor de la barra derecha.
Item {
    id: root

    required property var pal
    required property bool active

    property bool canWiden: true
    property bool canNarrow: true
    property var favIds: []

    signal widen()
    signal narrow()
    signal closeRequested()
    signal picked(string id)

    readonly property int railWidth: 44
    readonly property string userAgent: "tayama-sidebar/1.0"
    readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/tayama-sidebar"
    readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/tayama-sidebar/thumbs"
    readonly property string thumbScript: String(Qt.resolvedUrl("fetch-thumbs.sh")).replace("file://", "")
    readonly property int colCount: width >= 520 ? 3 : 2
    readonly property real colW: (grid.width - 6 * (colCount - 1)) / colCount

    // "danbooru" = todo el contenido; "safebooru" = solo apto para todo público
    property string booru: "danbooru"
    property string tags: ""
    property int page: 1
    property bool showFavs: false
    property bool busy: false
    property bool refetch: false
    property bool started: false
    property string status: ""
    property var posts: []
    property var pending: []
    property var cols: []

    // ---------- lógica ----------

    function hostFor() {
        return booru === "danbooru" ? "danbooru.donmai.us" : "safebooru.donmai.us"
    }

    function ratio(p) {
        var r = (p.w > 0 && p.h > 0) ? p.h / p.w : 1
        return Math.max(0.5, Math.min(2.4, r))
    }

    function relayout() {
        var n = colCount
        var cs = []
        var hs = []
        for (var i = 0; i < n; i++) {
            cs.push([])
            hs.push(0)
        }
        posts.forEach(function (p) {
            var k = 0
            for (var j = 1; j < n; j++) {
                if (hs[j] < hs[k])
                    k = j
            }
            cs[k].push(p)
            hs[k] += ratio(p)
        })
        cols = cs
    }

    onColCountChanged: relayout()

    function done() {
        busy = false
        if (refetch) {
            refetch = false
            fetchPage()
        }
    }

    function fail(msg) {
        status = msg
        done()
    }

    function search(t) {
        showFavs = false
        tags = String(t).trim()
        page = 1
        fetchPage()
    }

    function goPage(p) {
        if (p < 1)
            return
        page = p
        fetchPage()
    }

    function showFavorites() {
        showFavs = true
        page = 1
        fetchPage()
    }

    function setBooru(b) {
        if (booru === b)
            return
        booru = b
        page = 1
        saveBooru.command = ["sh", "-c", 'mkdir -p "$2" && printf "%s" "$1" > "$2/booru"', "sh", b, stateDir]
        saveBooru.running = true
        fetchPage()
    }

    function fetchPage() {
        if (busy) {
            refetch = true
            return
        }
        var q = tags
        var limit = 30
        if (showFavs) {
            if (favIds.length === 0) {
                posts = []
                relayout()
                status = "Aún no tienes favoritos. Pasa el cursor sobre la imagen y pulsa el corazón."
                return
            }
            q = "id:" + favIds.slice().reverse().slice(0, 100).join(",")
            limit = 100
        }
        busy = true
        status = "Cargando…"
        fetchProc.command = ["sh", "-c",
                             'curl -sS -m 20 -A "$1" --get --data-urlencode "tags=$2" -d "limit=$3" -d "page=$4" '
                             + '-w "\\n%{http_code}" "$5" 2>&1',
                             "sh", userAgent, q, String(limit), String(showFavs ? 1 : page),
                             "https://" + hostFor() + "/posts.json"]
        fetchProc.running = true
    }

    function onList(raw) {
        var lines = String(raw).replace(/\s+$/, "").split("\n")
        var code = lines.pop()
        var body = lines.join("\n")
        console.log("[booru] http=" + code + " body=" + body.slice(0, 200))
        if (!/^\d{3}$/.test(code) || code === "000") {
            fail("Sin conexión: " + (String(raw).trim().split("\n")[0] || "sin respuesta").slice(0, 60))
            return
        }
        var arr
        try {
            arr = JSON.parse(body)
        } catch (e) {
            fail("Respuesta no válida (HTTP " + code + ")")
            return
        }
        if (!Array.isArray(arr)) {
            fail(arr && arr.message ? arr.message : "Error HTTP " + code)
            return
        }
        var list = []
        arr.forEach(function (p) {
            if (p && p.id && p.preview_file_url && p.image_width && p.image_height)
                list.push({ id: String(p.id), w: p.image_width, h: p.image_height, thumb: p.preview_file_url })
        })
        if (list.length === 0) {
            posts = []
            relayout()
            status = "Sin resultados"
            done()
            return
        }
        pending = list
        var items = list.map(function (p) { return p.id + "=" + p.thumb })
        thumbProc.command = ["sh", thumbScript, cacheDir, userAgent].concat(items)
        thumbProc.running = true
    }

    Process {
        id: fetchProc
        stdout: StdioCollector {
            onStreamFinished: root.onList(text)
        }
    }

    Process {
        id: thumbProc
        onExited: {
            root.posts = root.pending
            root.status = ""
            root.relayout()
            grid.contentY = 0
            root.done()
        }
    }

    Process {
        id: saveBooru
    }

    Process {
        id: readBooru
        command: ["sh", "-c", 'cat "$1/booru" 2>/dev/null', "sh", root.stateDir]
        stdout: StdioCollector {
            onStreamFinished: {
                var b = text.trim()
                if (b === "danbooru" || b === "safebooru")
                    root.booru = b
            }
        }
    }

    Component.onCompleted: readBooru.running = true

    // La primera vez que se abre, carga lo más reciente
    onActiveChanged: {
        if (active && !started) {
            started = true
            search("")
        }
    }

    // ---------- carril de iconos ----------
    Rectangle {
        id: rail
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        width: root.railWidth
        color: root.pal.bgAlt

        Rectangle {
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            width: 1
            color: root.pal.line
        }

        Column {
            anchors.top: parent.top
            anchors.topMargin: 8
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 4

            IconBtn {
                pal: root.pal
                icon: "\uF03E"
                active: !root.showFavs
                onClicked: root.search(tagInput.text)
            }
            IconBtn {
                pal: root.pal
                icon: "\uF004"
                active: root.showFavs
                onClicked: root.showFavorites()
            }
        }

        Column {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 8
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 4

            IconBtn {
                pal: root.pal
                icon: "\uF067"
                enabled: root.canWiden
                onClicked: root.widen()
            }
            IconBtn {
                pal: root.pal
                icon: "\uF068"
                enabled: root.canNarrow
                onClicked: root.narrow()
            }
            IconBtn {
                pal: root.pal
                icon: "\uF00D"
                onClicked: root.closeRequested()
            }
        }
    }

    // ---------- contenido ----------
    Item {
        id: content
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: rail.right
        anchors.right: parent.right

        // Búsqueda por etiquetas
        Item {
            id: searchBar
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 8
            height: 36

            Rectangle {
                anchors.left: parent.left
                anchors.right: searchBtn.left
                anchors.rightMargin: 8
                height: parent.height
                radius: 0
                color: root.pal.bg
                border.color: tagInput.activeFocus ? root.pal.fg : root.pal.line
                border.width: 1

                TextInput {
                    id: tagInput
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
                    onAccepted: root.search(text)
                }

                Text {
                    anchors.fill: parent
                    anchors.margins: 8
                    verticalAlignment: Text.AlignVCenter
                    visible: tagInput.text === ""
                    text: "etiquetas (ej: blue_hair)"
                    color: root.pal.fgDim
                    font.family: root.pal.fontFamily
                    font.pixelSize: 14
                }
            }

            Btn {
                id: searchBtn
                pal: root.pal
                anchors.right: parent.right
                height: parent.height
                label: "Buscar"
                onClicked: root.search(tagInput.text)
            }
        }

        // Cuadrícula de miniaturas
        Flickable {
            id: grid
            anchors.top: searchBar.bottom
            anchors.topMargin: 0
            anchors.bottom: bottomBar.top
            anchors.bottomMargin: 8
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            contentWidth: width
            contentHeight: gridRow.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick

            Row {
                id: gridRow
                spacing: 6

                Repeater {
                    model: root.cols

                    delegate: Column {
                        id: colItem
                        required property var modelData
                        width: root.colW
                        spacing: 6

                        Repeater {
                            model: colItem.modelData

                            delegate: Rectangle {
                                id: tile
                                required property var modelData
                                width: colItem.width
                                height: Math.round(width * root.ratio(modelData))
                                radius: 0
                                color: root.pal.bgAlt
                                border.color: tileMouse.containsMouse ? root.pal.fg : root.pal.line
                                border.width: 1
                                clip: true

                                Image {
                                    anchors.fill: parent
                                    anchors.margins: 1
                                    source: "file://" + root.cacheDir + "/" + tile.modelData.id
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    smooth: true
                                    sourceSize.width: 420
                                }

                                MouseArea {
                                    id: tileMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.picked(tile.modelData.id)
                                }
                            }
                        }
                    }
                }
            }
        }

        // Mensaje cuando no hay miniaturas
        Text {
            anchors.centerIn: grid
            width: grid.width - 40
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            visible: root.posts.length === 0 && root.status !== ""
            text: root.status
            color: root.status.indexOf("Cargando") === 0 ? root.pal.fgDim : root.pal.fg
            font.family: root.pal.fontFamily
            font.pixelSize: 14
        }

        // Indicador de scroll
        Rectangle {
            visible: grid.contentHeight > grid.height + 1
            anchors.right: parent.right
            anchors.rightMargin: 2
            width: 3
            y: grid.y + grid.visibleArea.yPosition * grid.height
            height: Math.max(24, grid.visibleArea.heightRatio * grid.height)
            color: root.pal.line
        }

        // Barra inferior: páginas y fuente
        Item {
            id: bottomBar
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 8
            height: 76

            Item {
                id: pager
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 32

                Btn {
                    id: prevBtn
                    pal: root.pal
                    anchors.left: parent.left
                    width: 40
                    height: parent.height
                    label: "‹"
                    enabled: !root.showFavs && root.page > 1 && !root.busy
                    onClicked: root.goPage(root.page - 1)
                }

                Text {
                    anchors.left: prevBtn.right
                    anchors.right: nextBtn.left
                    height: parent.height
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    text: root.showFavs
                          ? "Favoritos · " + root.favIds.length
                          : (root.status !== "" && root.posts.length > 0 ? root.status : "página " + root.page)
                    color: root.pal.fg
                    font.family: root.pal.fontFamily
                    font.pixelSize: 14
                }

                Btn {
                    id: nextBtn
                    pal: root.pal
                    anchors.right: refreshBtn.left
                    anchors.rightMargin: 6
                    width: 40
                    height: parent.height
                    label: "›"
                    enabled: !root.showFavs && !root.busy && root.posts.length > 0
                    onClicked: root.goPage(root.page + 1)
                }

                Btn {
                    id: refreshBtn
                    pal: root.pal
                    anchors.right: parent.right
                    width: 40
                    height: parent.height
                    label: "↻"
                    enabled: !root.busy
                    onClicked: root.fetchPage()
                }
            }

            Row {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                height: 32
                spacing: 6

                Btn {
                    pal: root.pal
                    width: (parent.width - parent.spacing) / 2
                    height: parent.height
                    label: "Danbooru"
                    active: root.booru === "danbooru"
                    onClicked: root.setBooru("danbooru")
                }
                Btn {
                    pal: root.pal
                    width: (parent.width - parent.spacing) / 2
                    height: parent.height
                    label: "Safebooru"
                    active: root.booru === "safebooru"
                    onClicked: root.setBooru("safebooru")
                }
            }
        }
    }
}
