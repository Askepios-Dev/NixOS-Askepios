import QtQuick

// Barra derecha: tarjetas con scroll (imagen, reproductor, calendario, recursos)
// y un carril de iconos pegado al borde con atajos a cada tarjeta.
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
    signal favToggled(string id)

    readonly property int railWidth: 44
    readonly property int gap: 8

    // Post que se está mostrando (la barra izquierda lo marca)
    readonly property string currentId: images.postId

    function loadPost(id) {
        images.loadPost(id)
    }

    function scrollTo(item) {
        var target = Math.max(0, Math.min(item.y, flick.contentHeight - flick.height))
        scrollAnim.to = target
        scrollAnim.restart()
    }

    // Tarjeta que está arriba del todo (resalta el icono del carril)
    readonly property int section: {
        var y = flick.contentY + 40
        if (y >= res.y)
            return 3
        if (y >= cal.y)
            return 2
        if (y >= media.y)
            return 1
        return 0
    }

    NumberAnimation {
        id: scrollAnim
        target: flick
        property: "contentY"
        duration: 180
        easing.type: Easing.OutCubic
    }

    // ---------- contenido ----------
    Flickable {
        id: flick
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: rail.left
        anchors.leftMargin: 9
        anchors.rightMargin: 8
        anchors.topMargin: 8
        anchors.bottomMargin: 8
        contentWidth: width
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        // Altura que sobra cuando las tarjetas no llenan el panel
        readonly property real spare: Math.max(0, height
            - (images.implicitHeight + media.implicitHeight + cal.baseHeight + res.baseHeight)
            - 3 * root.gap - 2)
        readonly property real calExtra: Math.min(spare * 0.55, 120)
        readonly property real resExtra: Math.min(spare * 0.45, 120)
        readonly property real leftover: Math.max(0, spare - calExtra - resExtra)

        Column {
            id: col
            width: flick.width
            spacing: root.gap + flick.leftover / 3

            ImageCard {
                id: images
                width: col.width
                pal: root.pal
                active: root.active
                maxHeight: flick.height * 0.8
                favIds: root.favIds
                onFavToggled: (id) => root.favToggled(id)
            }
            MediaCard {
                id: media
                width: col.width
                pal: root.pal
                active: root.active
            }
            CalendarCard {
                id: cal
                width: col.width
                pal: root.pal
                active: root.active
                extra: flick.calExtra
            }
            ResourcesCard {
                id: res
                width: col.width
                pal: root.pal
                active: root.active
                extra: flick.resExtra
            }
        }
    }

    // Indicador de scroll
    Rectangle {
        visible: flick.contentHeight > flick.height + 1
        anchors.right: rail.left
        anchors.rightMargin: 2
        width: 3
        y: flick.y + flick.visibleArea.yPosition * flick.height
        height: Math.max(24, flick.visibleArea.heightRatio * flick.height)
        color: root.pal.line
    }

    // ---------- carril de iconos ----------
    Rectangle {
        id: rail
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        width: root.railWidth
        color: root.pal.cardBg

        Rectangle {
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: parent.left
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
                tip: "Imagen"
                tipSide: "left"
                active: root.section === 0
                onClicked: root.scrollTo(images)
            }
            IconBtn {
                pal: root.pal
                icon: "\uF001"
                tip: "Reproductor"
                tipSide: "left"
                active: root.section === 1
                onClicked: root.scrollTo(media)
            }
            IconBtn {
                pal: root.pal
                icon: "\uF073"
                tip: "Calendario"
                tipSide: "left"
                active: root.section === 2
                onClicked: root.scrollTo(cal)
            }
            IconBtn {
                pal: root.pal
                icon: "\uF2DB"
                tip: "Recursos"
                tipSide: "left"
                active: root.section === 3
                onClicked: root.scrollTo(res)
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
                tip: "Más ancho"
                tipSide: "left"
                enabled: root.canWiden
                onClicked: root.widen()
            }
            IconBtn {
                pal: root.pal
                icon: "\uF068"
                tip: "Más estrecho"
                tipSide: "left"
                enabled: root.canNarrow
                onClicked: root.narrow()
            }
            IconBtn {
                pal: root.pal
                icon: "\uF00D"
                tip: "Cerrar"
                tipSide: "left"
                onClicked: root.closeRequested()
            }
        }
    }
}
