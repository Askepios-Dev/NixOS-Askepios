import QtQuick
import Quickshell.Services.Mpris

// Reproductor: toma el reproductor MPRIS que esté sonando (Spotify, navegador, etc.).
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
    color: pal.bgAlt
    border.color: pal.line
    border.width: 1

    Timer {
        interval: 1000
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
            text: root.player ? "REPRODUCIENDO  ·  " + String(root.player.identity).toUpperCase() : "REPRODUCTOR"
            color: root.pal.fgDim
            font.family: root.pal.fontFamily
            font.pixelSize: 13
            font.bold: true
            font.letterSpacing: 2
        }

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
