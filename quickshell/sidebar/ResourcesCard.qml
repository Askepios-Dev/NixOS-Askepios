import QtQuick
import Quickshell.Io

// Recursos del sistema: CPU, RAM, disco raíz y temperatura.
// No consulta la GPU NVIDIA a propósito: despertarla cada pocos segundos gasta batería.
Rectangle {
    id: root

    required property var pal
    required property bool active

    property real cpu: 0
    property real memUsed: 0
    property real memTotal: 0
    property real diskUsed: 0
    property real diskTotal: 0
    property real temp: -1
    property var prevStat: null
    property int tick: 0

    function gib(bytes) {
        return (bytes / 1073741824).toFixed(1)
    }

    function parseStat(t) {
        var f = t.split("\n")[0].trim().split(/\s+/).slice(1).map(Number)
        if (f.length < 5)
            return
        var idle = f[3] + (f[4] || 0)
        var total = 0
        for (var i = 0; i < Math.min(f.length, 8); i++)
            total += f[i]
        if (prevStat !== null) {
            var dt = total - prevStat.total
            var di = idle - prevStat.idle
            if (dt > 0)
                cpu = Math.max(0, Math.min(100, (1 - di / dt) * 100))
        }
        prevStat = { total: total, idle: idle }
    }

    function parseMem(t) {
        var m = {}
        t.split("\n").forEach(function (l) {
            var p = l.split(":")
            if (p.length > 1)
                m[p[0].trim()] = parseInt(p[1].trim())
        })
        memTotal = (m.MemTotal || 0) * 1024
        memUsed = Math.max(0, (m.MemTotal || 0) - (m.MemAvailable || 0)) * 1024
    }

    onActiveChanged: if (active) {
        prevStat = null
        tick = 0
    }

    // Altura extra que reparte el panel (se vuelve espacio entre barras)
    property real extra: 0
    readonly property int meterCount: temp >= 0 ? 4 : 3
    readonly property real baseHeight: 24 + meterCount * 38 + (meterCount - 1) * 12

    implicitHeight: col.implicitHeight + 24
    radius: 0
    color: pal.cardBg
    border.color: pal.line
    border.width: 1

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: root.parseStat(text())
    }

    FileView {
        id: mem
        path: "/proc/meminfo"
        onLoaded: root.parseMem(text())
    }

    Process {
        id: diskProc
        command: ["df", "-B1", "--output=used,size", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                var l = text.trim().split("\n")
                if (l.length > 1) {
                    var p = l[1].trim().split(/\s+/)
                    root.diskUsed = Number(p[0])
                    root.diskTotal = Number(p[1])
                }
            }
        }
    }

    Process {
        id: tempProc
        command: ["sh", "-c",
                  'for d in /sys/class/hwmon/hwmon*; do n=$(cat "$d/name" 2>/dev/null); '
                  + 'case "$n" in k10temp|coretemp) cat "$d/temp1_input"; exit;; esac; done']
        stdout: StdioCollector {
            onStreamFinished: {
                var v = parseInt(text.trim())
                root.temp = isNaN(v) ? -1 : v / 1000
            }
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: root.active
        triggeredOnStart: true
        onTriggered: {
            stat.reload()
            mem.reload()
            if (root.tick % 15 === 0 && !diskProc.running)
                diskProc.running = true
            if (root.tick % 2 === 0 && !tempProc.running)
                tempProc.running = true
            root.tick++
        }
    }

    Column {
        id: col
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 12 + root.extra / Math.max(1, root.meterCount - 1)

        Meter {
            pal: root.pal
            width: parent.width
            label: "CPU"
            value: Math.round(root.cpu) + "%"
            frac: root.cpu / 100
        }

        Meter {
            pal: root.pal
            width: parent.width
            label: "RAM"
            value: root.gib(root.memUsed) + " / " + root.gib(root.memTotal) + " GiB"
            frac: root.memTotal > 0 ? root.memUsed / root.memTotal : 0
        }

        Meter {
            pal: root.pal
            width: parent.width
            label: "DISCO  /"
            value: root.gib(root.diskUsed) + " / " + root.gib(root.diskTotal) + " GiB"
            frac: root.diskTotal > 0 ? root.diskUsed / root.diskTotal : 0
        }

        Meter {
            visible: root.temp >= 0
            pal: root.pal
            width: parent.width
            label: "TEMP CPU"
            value: Math.round(root.temp) + " °C"
            frac: root.temp / 100
        }
    }
}
