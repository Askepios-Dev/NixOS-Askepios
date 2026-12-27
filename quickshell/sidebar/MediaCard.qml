import QtQuick
import Quickshell.Io
import Quickshell.Services.Mpris

// Reproductor: toma el reproductor MPRIS que esté sonando (Spotify, navegador, etc.)
// y muestra la letra sincronizada (lrclib.net) con la línea actual resaltada.
Rectangle {
    id: root

    required property var pal
    required property bool active

    readonly property var player: {
        var list = Mpris.players.values
        var first = null
        for (var i = 0; i < list.length; i++) {
            if (list[i].isPlaying)
                return list[i]
            if (first === null)
                first = list[i]
        }
        return first
    }

    // ---------- letras ----------
    readonly property string trackKey: player
        ? String(player.trackTitle || "") + "|" + String(player.trackArtist || "") : ""
    property var lyrics: []
    property string fetchedKey: ""
    property bool refetch: false

    readonly property int lyricIndex: {
        if (!player || lyrics.length === 0)
            return -1
        var p = player.position + 0.25
        var idx = -1
        for (var i = 0; i < lyrics.length; i++) {
            if (lyrics[i].t <= p)
                idx = i
            else
                break
        }
        return idx
    }

    function lineText(k) {
        var i = lyricIndex + k
        return (lyrics.length > 0 && i >= 0 && i < lyrics.length) ? lyrics[i].text : ""
    }

    function cleanTitle(t) {
        var c = t.replace(/\s*[\(\[][^\)\]]*[\)\]]/g, "")
                 .replace(/\s+-\s+.*(remaster|version|mono|stereo|live|edit|mix|radio|single).*$/i, "")
                 .trim()
        return c !== "" ? c : t
    }

    function parseLrc(text) {
        var out = []
        String(text).split("\n").forEach(function (line) {
            var re = /\[(\d+):(\d+(?:\.\d+)?)\]/g
            var m
            var times = []
            while ((m = re.exec(line)) !== null)
                times.push(parseInt(m[1]) * 60 + parseFloat(m[2]))
            var txt = line.replace(/\[[^\]]*\]/g, "").trim()
            if (txt === "")
                return
            times.forEach(function (t) { out.push({ t: t, text: txt }) })
        })
        out.sort(function (a, b) { return a.t - b.t })
        return out
    }

    function loadLyrics() {
        lyrics = []
        if (!player || !player.trackTitle)
            return
        if (lyricProc.running) {
            refetch = true
            return
        }
        fetchedKey = trackKey
        var title = cleanTitle(String(player.trackTitle))
        var artist = String(player.trackArtist || "").split(/,|;|&/)[0].trim()
        lyricProc.command = ["curl", "-sS", "-m", "15", "-A", "tayama-sidebar/1.0", "--get",
                             "--data-urlencode", "track_name=" + title,
                             "--data-urlencode", "artist_name=" + artist,
                             "https://lrclib.net/api/search"]
        lyricProc.running = true
    }

    function onLyrics(raw) {
        if (fetchedKey !== trackKey)
            return
        var arr
        try {
            arr = JSON.parse(raw)
        } catch (e) {
            return
        }
        if (!Array.isArray(arr))
            return
        var len = player ? player.length : 0
        var best = null
        var bestDiff = 1e9
        arr.forEach(function (it) {
            if (!it || !it.syncedLyrics)
                return
            var d = Math.abs((it.duration || 0) - len)
            if (d < bestDiff) {
                best = it
                bestDiff = d
            }
        })
        // Si la duración no coincide, la letra estaría desfasada: mejor no mostrarla
        if (best && (len <= 0 || bestDiff <= 8))
            lyrics = parseLrc(best.syncedLyrics)
    }

    onTrackKeyChanged: loadLyrics()
    Component.onCompleted: loadLyrics()

    Process {
        id: lyricProc
        stdout: StdioCollector {
            onStreamFinished: root.onLyrics(text)
        }
        onExited: {
            if (root.refetch) {
                root.refetch = false
                root.loadLyrics()
            }
        }
    }

    // ---------- interfaz ----------

    function fmt(sec) {
        var s = Math.max(0, Math.floor(sec))
        var m = Math.floor(s / 60)
        s = s % 60
        return m + ":" + (s < 10 ? "0" : "") + s
    }

    // Portada proporcional al ancho del panel
    readonly property real artSize: Math.min(110, Math.round((width - 24) * 0.34))

    implicitHeight: col.implicitHeight + 24
    radius: 0
    color: pal.cardBg
    border.color: pal.line
    border.width: 1

    Timer {
        interval: root.lyrics.length > 0 ? 300 : 1000
        repeat: true
        running: root.active && root.player !== null && root.player.isPlaying
        onTriggered: if (root.player) root.player.positionChanged()
    }

    Column {
        id: col
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 10

        Text {
            visible: root.player === null
            text: "Nada en reproducción"
            color: root.pal.fg
            font.family: root.pal.fontFamily
            font.pixelSize: 14
        }

        Row {
            visible: root.player !== null
            width: parent.width
            spacing: 12

            Rectangle {
                width: root.artSize
                height: root.artSize
                radius: 0
                color: root.pal.bg
                border.color: root.pal.line
                border.width: 1
                clip: true

                Image {
                    anchors.fill: parent
                    anchors.margins: 1
                    source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                }
            }

            Column {
                width: parent.width - root.artSize - parent.spacing
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: root.player ? (root.player.trackTitle || "Sin título") : ""
                    color: root.pal.fgHi
                    font.family: root.pal.fontFamily
                    font.pixelSize: 16
                    font.bold: true
                }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: root.player ? (root.player.trackArtist || "Artista desconocido") : ""
                    color: root.pal.fg
                    font.family: root.pal.fontFamily
                    font.pixelSize: 14
                }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: root.player ? (root.player.trackAlbum || "") : ""
                    color: root.pal.fgDim
                    font.family: root.pal.fontFamily
                    font.pixelSize: 13
                }
            }
        }

        // Letra: línea anterior, actual (hasta 2 líneas) y siguiente
        Column {
            visible: root.player !== null && root.lyrics.length > 0
            width: parent.width
            spacing: 2

            Text {
                width: parent.width
                height: 20
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                text: root.lineText(-1)
                color: root.pal.fgDim
                font.family: root.pal.fontFamily
                font.pixelSize: 13
            }
            Text {
                width: parent.width
                height: 42
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
                text: root.lineText(0)
                color: root.pal.fgHi
                font.family: root.pal.fontFamily
                font.pixelSize: 15
                font.bold: true
            }
            Text {
                width: parent.width
                height: 20
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                text: root.lineText(1)
                color: root.pal.fgDim
                font.family: root.pal.fontFamily
                font.pixelSize: 13
            }
        }

        // Barra de progreso (clic para saltar)
        Item {
            visible: root.player !== null
            width: parent.width
            height: 16

            Rectangle {
                id: bar
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 8
                color: root.pal.bg
                border.color: root.pal.line
                border.width: 1

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.margins: 1
                    width: (bar.width - 2) * (root.player && root.player.length > 0
                                             ? Math.min(1, root.player.position / root.player.length) : 0)
                    color: root.pal.fg
                }
            }

            MouseArea {
                anchors.fill: parent
                enabled: root.player !== null && root.player.canSeek && root.player.positionSupported
                cursorShape: Qt.PointingHandCursor
                onClicked: (mouse) => root.player.position = (mouse.x / width) * root.player.length
            }
        }

        Item {
            visible: root.player !== null
            width: parent.width
            height: 16

            Text {
                anchors.left: parent.left
                text: root.player ? root.fmt(root.player.position) : "0:00"
                color: root.pal.fgDim
                font.family: root.pal.fontFamily
                font.pixelSize: 13
            }
            Text {
                anchors.right: parent.right
                text: root.player ? root.fmt(root.player.length) : "0:00"
                color: root.pal.fgDim
                font.family: root.pal.fontFamily
                font.pixelSize: 13
            }
        }

        Row {
            visible: root.player !== null
            width: parent.width
            spacing: 8

            Btn {
                pal: root.pal
                width: Math.floor((parent.width - 16) / 3)
                label: "◀◀"
                enabled: root.player !== null && root.player.canGoPrevious
                onClicked: root.player.previous()
            }
            Btn {
                pal: root.pal
                width: Math.floor((parent.width - 16) / 3)
                label: root.player && root.player.isPlaying ? "❚❚" : "▶"
                enabled: root.player !== null && root.player.canTogglePlaying
                onClicked: root.player.togglePlaying()
            }
            Btn {
                pal: root.pal
                width: Math.floor((parent.width - 16) / 3)
                label: "▶▶"
                enabled: root.player !== null && root.player.canGoNext
                onClicked: root.player.next()
            }
        }
    }
}
