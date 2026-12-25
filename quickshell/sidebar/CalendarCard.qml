import QtQuick

// Calendario mensual, semana empezando en lunes. Clic en el título para volver a hoy.
Rectangle {
    id: root

    required property var pal
    required property bool active

    readonly property var monthNames: ["Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio",
                                       "Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"]
    readonly property var dayNames: ["L", "M", "X", "J", "V", "S", "D"]

    property int todayY: new Date().getFullYear()
    property int todayM: new Date().getMonth()
    property int todayD: new Date().getDate()
    property int year: todayY
    property int month: todayM

    readonly property int offset: (new Date(year, month, 1).getDay() + 6) % 7
    readonly property int dim: new Date(year, month + 1, 0).getDate()
    readonly property int rows: Math.ceil((offset + dim) / 7)

    function goToday() {
        var n = new Date()
        todayY = n.getFullYear()
        todayM = n.getMonth()
        todayD = n.getDate()
        year = todayY
        month = todayM
    }

    function shift(delta) {
        var m = month + delta
        year += Math.floor(m / 12)
        month = ((m % 12) + 12) % 12
    }

    onActiveChanged: if (active) goToday()

    implicitHeight: col.implicitHeight + 24
    radius: 0
    color: pal.bgAlt
    border.color: pal.line
    border.width: 1

    Column {
        id: col
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 10

        Text {
            text: "CALENDARIO"
            color: root.pal.fgDim
            font.family: root.pal.fontFamily
            font.pixelSize: 13
            font.bold: true
            font.letterSpacing: 2
        }

        Item {
            width: parent.width
            height: 32

            Btn {
                pal: root.pal
                anchors.left: parent.left
                width: 40
                height: parent.height
                label: "◀"
                onClicked: root.shift(-1)
            }

            Text {
                anchors.centerIn: parent
                text: root.monthNames[root.month] + " " + root.year
                color: root.pal.fgHi
                font.family: root.pal.fontFamily
                font.pixelSize: 16
                font.bold: true

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.goToday()
                }
            }

            Btn {
                pal: root.pal
                anchors.right: parent.right
                width: 40
                height: parent.height
                label: "▶"
                onClicked: root.shift(1)
            }
        }

        Grid {
            id: grid
            columns: 7
            width: parent.width

            Repeater {
                model: 7
                delegate: Item {
                    required property int index
                    width: grid.width / 7
                    height: 24

                    Text {
                        anchors.centerIn: parent
                        text: root.dayNames[parent.index]
                        color: root.pal.fgDim
                        font.family: root.pal.fontFamily
                        font.pixelSize: 13
                    }
                }
            }

            Repeater {
                model: root.rows * 7
                delegate: Rectangle {
                    id: cell
                    required property int index
                    readonly property int day: index - root.offset + 1
                    readonly property bool valid: day >= 1 && day <= root.dim
                    readonly property bool isToday: valid && day === root.todayD
                                                    && root.month === root.todayM && root.year === root.todayY

                    width: grid.width / 7
                    height: 32
                    radius: 0
                    color: isToday ? root.pal.fg : "transparent"

                    Text {
                        anchors.centerIn: parent
                        visible: cell.valid
                        text: cell.day
                        color: cell.isToday ? root.pal.bg : (cell.index % 7 >= 5 ? root.pal.fgDim : root.pal.fg)
                        font.family: root.pal.fontFamily
                        font.pixelSize: 14
                        font.bold: cell.isToday
                    }
                }
            }
        }
    }
}
