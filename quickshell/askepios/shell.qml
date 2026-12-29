import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.SystemTray
import Quickshell.Services.Notifications
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

ShellRoot {
    id: root

    // =========================================================
    // TEMA 
    // =========================================================

    readonly property color accent: "#e9e4d4"
    readonly property color accentText: "#161614"
    readonly property color bg: "#f0161614"
    readonly property color bgBar: "#d9161614"
    readonly property color surface: "#1e1e1b"
    readonly property color surfaceHi: "#2a2a26"

    // Sidebar translucida. Formato #AARRGGBB: AA = opacidad (ff = solida,
    // 00 = invisible). Sube o baja AA para ajustar la transparencia.
    readonly property color sidebarBg: "#cc161614"
    readonly property color sidebarSurface: "#b31e1e1b"
    readonly property color sidebarSurfaceHi: "#b32a2a26"
    readonly property color border: "#4a4943"
    readonly property color textDim: "#8e8b80"
    readonly property color danger: "#c9695c"
    readonly property int radius: 0
    readonly property string fontFamily: "Iosevka Nerd Font Mono"

    readonly property string home: Quickshell.env("HOME")
    readonly property string stateDir: home + "/.local/state/qs-sidebar"
    readonly property string cacheDir: home + "/.cache/qs-sidebar"
    readonly property string userAgent: "quickshell-sidebar/1.0"

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // Prefiere Spotify si esta abierto; si no, el primer reproductor
    property var player: {
        var list = Mpris.players.values

        for (var i = 0; i < list.length; i++) {
            var id = list[i].identity ? list[i].identity.toLowerCase() : ""

            if (id.includes("spotify"))
                return list[i]
        }

        return list.length > 0 ? list[0] : null
    }

    property var cavaValues: []

    // =========================================================
    // ESTADO PERSISTENTE
    // Se guarda en ~/.local/state/qs-sidebar/state.json:
    // ultima imagen, tags, rating, secciones visibles, apps recientes.
    // =========================================================

    property bool showImage: true
    property bool showMedia: true
    property bool showCalendar: true
    property bool showSystem: true
    property bool showNotifs: true

    property var appUsage: ({})

    // No molestar: no muestra avisos flotantes (igual quedan en el historial)
    property bool dnd: false

    function sectionOn(key) {
        if (key === "image")
            return root.showImage

        if (key === "media")
            return root.showMedia

        if (key === "calendar")
            return root.showCalendar

        if (key === "notifs")
            return root.showNotifs

        return root.showSystem
    }

    function toggleSection(key) {
        if (key === "image")
            root.showImage = !root.showImage
        else if (key === "media")
            root.showMedia = !root.showMedia
        else if (key === "calendar")
            root.showCalendar = !root.showCalendar
        else if (key === "notifs")
            root.showNotifs = !root.showNotifs
        else
            root.showSystem = !root.showSystem

        saveTimer.restart()
    }

    function buildState() {
        return JSON.stringify({
            post: root.sbCurrent,
            tags: root.sbTags,
            rating: root.sbRating,
            sections: {
                image: root.showImage,
                media: root.showMedia,
                calendar: root.showCalendar,
                system: root.showSystem,
                notifs: root.showNotifs
            },
            usage: root.appUsage,
            dnd: root.dnd,
            favorites: root.sbFavorites,
            wallpaper: root.wpCurrent,
            leftTab: root.leftTab,
            booru: {
                tags: root.bvTags,
                rating: root.bvRating,
                limit: root.bvLimit,
                cols: root.bvCols
            },
            calc: {
                deg: root.calcDeg,
                prog: root.calcProg,
                bits: root.calcBits,
                ans: root.calcAns,
                vars: root.calcVars,
                history: root.calcHistory.slice(0, 30)
            }
        })
    }

    function restoreState(text) {
        if (!text || text.trim() === "")
            return

        try {
            var st = JSON.parse(text)

            if (typeof st.tags === "string") {
                root.sbTags = st.tags
                tagField.text = st.tags
            }

            if (st.rating && root.sbRatings.indexOf(st.rating) >= 0)
                root.sbRating = st.rating

            if (st.sections) {
                if (st.sections.image !== undefined)
                    root.showImage = st.sections.image

                if (st.sections.media !== undefined)
                    root.showMedia = st.sections.media

                if (st.sections.calendar !== undefined)
                    root.showCalendar = st.sections.calendar

                if (st.sections.system !== undefined)
                    root.showSystem = st.sections.system

                if (st.sections.notifs !== undefined)
                    root.showNotifs = st.sections.notifs
            }

            if (st.usage)
                root.appUsage = st.usage

            if (st.dnd !== undefined)
                root.dnd = !!st.dnd

            if (Array.isArray(st.favorites))
                root.sbFavorites = st.favorites

            if (typeof st.wallpaper === "string" && st.wallpaper !== "") {
                root.wpCurrent = st.wallpaper
                root.validateWallpaper()

                // con un demonio externo hay que volver a aplicarlo al iniciar
                if (!root.wpDraw)
                    Quickshell.execDetached(root.wpExternalCmd.concat([root.wpCurrent]))
            }

            if (st.leftTab === "booru" || st.leftTab === "calc")
                root.leftTab = st.leftTab

            if (st.booru) {
                if (typeof st.booru.tags === "string") {
                    root.bvTags = st.booru.tags
                    bvTagField.text = st.booru.tags
                }

                if (st.booru.rating && root.sbRatings.indexOf(st.booru.rating) >= 0)
                    root.bvRating = st.booru.rating

                if (root.bvLimits.indexOf(st.booru.limit) >= 0)
                    root.bvLimit = st.booru.limit

                if (st.booru.cols >= 2 && st.booru.cols <= 4)
                    root.bvCols = st.booru.cols
            }

            if (st.calc) {
                if (st.calc.deg !== undefined)
                    root.calcDeg = !!st.calc.deg

                if (st.calc.prog !== undefined)
                    root.calcProg = !!st.calc.prog

                if (st.calc.bits === 8 || st.calc.bits === 16
                        || st.calc.bits === 32 || st.calc.bits === 53)
                    root.calcBits = st.calc.bits

                if (typeof st.calc.ans === "number")
                    root.calcAns = st.calc.ans

                if (st.calc.vars)
                    root.calcVars = st.calc.vars

                if (Array.isArray(st.calc.history))
                    root.calcHistory = st.calc.history
            }

            // ultima imagen vista: se vuelve a mostrar (desde el cache)
            if (st.post && st.post.id && st.post.image && st.post.ext
                    && root.sbPosts.length === 0) {
                root.sbPosts = [st.post]
                root.sbIndex = 0
            }
        } catch (e) {
            console.log("[qs] estado invalido, se ignora: " + e)
        }
    }

    FileView {
        id: stateFile

        path: root.stateDir + "/state.json"

        onLoaded: root.restoreState(text())
    }

    Timer {
        id: saveTimer

        interval: 500

        onTriggered: {
            if (stateWriter.running)
                return

            stateWriter.command = [
                "sh", "-c",
                'mkdir -p "$1" && printf "%s" "$2" > "$1/state.json"',
                "sh", root.stateDir, root.buildState()
            ]

            stateWriter.running = true
        }
    }

    Process {
        id: stateWriter
    }

    // limpia imagenes de mas de 30 dias del cache al iniciar
    Process {
        running: true

        command: [
            "sh", "-c",
            'find "$1" -type f -mtime +30 -delete 2>/dev/null; true',
            "sh", root.cacheDir
        ]
    }

    // =========================================================
    // ABRIR / CERRAR (atajos, botones e IPC usan lo mismo)
    // =========================================================

    // Al hacer click en un boton de la barra con un popup abierto, el
    // focus grab lo cierra primero y luego el click lo reabriria.
    // Con estas marcas de tiempo ignoramos esa reapertura inmediata.
    property double launcherClosedAt: 0
    property double powerClosedAt: 0

    function toggleLauncher() {
        if (!launcher.visible && Date.now() - root.launcherClosedAt < 250)
            return

        powerMenu.visible = false
        launcher.visible = !launcher.visible
    }

    function togglePower() {
        if (!powerMenu.visible && Date.now() - root.powerClosedAt < 250)
            return

        launcher.visible = false
        powerMenu.visible = !powerMenu.visible
    }

    function toggleSidebar() {
        root.sidebarOpen = !root.sidebarOpen

        if (root.sidebarOpen) {
            root.updateCover()

            // primera vez que se abre y no hay imagen guardada: trae una
            if (root.sbPosts.length === 0)
                root.fetchRandom()
        }
    }

    // En hyprland.lua:
    //   hl.bind("SUPER + R", hl.dsp.global("quickshell:sidebar"))
    GlobalShortcut {
        name: "launcher"
        description: "Open application launcher"

        onPressed: {
            console.log("[qs] shortcut: launcher")
            root.toggleLauncher()
        }
    }

    GlobalShortcut {
        name: "power"
        description: "Open power menu"

        onPressed: {
            console.log("[qs] shortcut: power")
            root.togglePower()
        }
    }

    GlobalShortcut {
        name: "sidebar"
        description: "Toggle right sidebar"

        onPressed: {
            console.log("[qs] shortcut: sidebar")
            root.toggleSidebar()
        }
    }

    // Alternativa por IPC (usa UNA de las dos formas, no las dos):
    //   hl.bind("SUPER + R", hl.dsp.exec_cmd("qs ipc call sidebar toggle"))
    IpcHandler {
        target: "sidebar"

        function toggle(): void {
            root.toggleSidebar()
        }
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            root.toggleLauncher()
        }
    }

    IpcHandler {
        target: "power"

        function toggle(): void {
            root.togglePower()
        }
    }

    // En hyprland.lua:
    //   hl.bind(mainMod .. " + N", hl.dsp.global("quickshell:notifications"))
    GlobalShortcut {
        name: "notifications"
        description: "Toggle notification history"

        onPressed: root.toggleNotifPanel()
    }

    IpcHandler {
        target: "notifications"

        function toggle(): void {
            root.toggleNotifPanel()
        }

        function dnd(): void {
            root.toggleDnd()
        }
    }

    // En hyprland.lua:
    //   hl.bind(mainMod .. " + W", hl.dsp.global("quickshell:wallpapers"))
    GlobalShortcut {
        name: "wallpapers"
        description: "Open wallpaper selector"

        onPressed: {
            console.log("[qs] shortcut: wallpapers")
            root.toggleWallpapers()
        }
    }

    IpcHandler {
        target: "wallpapers"

        function toggle(): void {
            root.toggleWallpapers()
        }
    }

    // En hyprland.lua:
    //   hl.bind(mainMod .. " + L", hl.dsp.global("quickshell:leftbar"))
    GlobalShortcut {
        name: "leftbar"
        description: "Toggle left sidebar (booru + calculator)"

        onPressed: {
            console.log("[qs] shortcut: leftbar")
            root.toggleLeftbar()
        }
    }

    IpcHandler {
        target: "leftbar"

        function toggle(): void {
            root.toggleLeftbar()
        }
    }

    // =========================================================
    // CAVA
    // =========================================================

    Process {
        id: cavaProcess

        running: true

        command: [
            "sh",
            "-c",
            "sleep 5; printf '%s\\n' " +
            "'[general]' " +
            "'bars = 18' " +
            "'framerate = 30' " +
            "'[input]' " +
            "'method = pipewire' " +
            "'source = auto' " +
            "'channels = mono' " +
            "'mono_option = average' " +
            "'[output]' " +
            "'method = raw' " +
            "'raw_target = /dev/stdout' " +
            "'data_format = ascii' " +
            "'ascii_max_range = 1000' " +
            "'bar_delimiter = 32' " +
            "'frame_delimiter = 10' " +
            "| cava -p /dev/stdin"
        ]

        stdout: SplitParser {
            splitMarker: "\n"

            onRead: data => {
                if (!data)
                    return

                var parts = data.trim().split(/\s+/)
                var values = []

                for (var i = 0; i < parts.length; i++) {
                    var value = Number(parts[i])

                    if (!isNaN(value)) {
                        values.push(Math.max(0, Math.min(1, value / 1000)))
                    }
                }

                if (values.length > 0) {
                    root.cavaValues = values
                }
            }
        }

        stderr: SplitParser {
            splitMarker: "\n"

            onRead: data => {
                if (data)
                    console.log("CAVA: " + data)
            }
        }
    }

    // =========================================================
    // VOLUMEN
    // =========================================================

    property string volumeText: "\uf026 --%"
    property int volumeValue: -1   // -1 = aun no se ha leido
    property bool volumeMuted: false

    Process {
        id: volumeProcess

        command: ["sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@"]

        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split(" ")
                var volume = parseFloat(parts[1])

                if (!isNaN(volume)) {
                    var percentage = Math.round(volume * 100)
                    var muted = data.includes("[MUTED]")
                    var icon

                    if (muted || percentage === 0)
                        icon = "\uf026"
                    else if (percentage < 50)
                        icon = "\uf027"
                    else
                        icon = "\uf028"

                    // cambio de volumen o de mute (no la primera lectura): muestra el OSD
                    var changed = root.volumeValue >= 0
                        && (percentage !== root.volumeValue || muted !== root.volumeMuted)

                    root.volumeValue = percentage
                    root.volumeMuted = muted
                    root.volumeText = icon + " " + percentage + "%"

                    if (changed)
                        root.showOsd("volume")
                }
            }
        }
    }

    Timer {
        interval: 250
        running: true
        repeat: true
        triggeredOnStart: true

        onTriggered: volumeProcess.running = true
    }

    // =========================================================
    // INDICADOR (OSD) DE VOLUMEN Y BRILLO
    // Sale abajo al centro 1.5 s cada vez que cambia el volumen (o el
    // mute) o el brillo, sin importar como lo cambies: teclas, la rueda
    // del mouse sobre el volumen de la barra, pavucontrol, etc.
    // El brillo se lee de /sys/class/backlight (no necesita permisos).
    // =========================================================

    property bool osdOpen: false
    property string osdKind: "volume"      // "volume" o "brightness"

    property int brightValue: 0
    property bool hasBacklight: false
    property var brightPrev: ({})

    // 0..1 que llena la barra del OSD
    readonly property real osdFrac:
        root.osdKind === "volume"
            ? (root.volumeMuted ? 0 : Math.min(1, Math.max(0, root.volumeValue) / 100))
            : Math.min(1, root.brightValue / 100)

    readonly property string osdIcon: {
        if (root.osdKind === "brightness")
            return "\uf185"

        if (root.volumeMuted || root.volumeValue <= 0)
            return "\uf026"

        return root.volumeValue < 50 ? "\uf027" : "\uf028"
    }

    readonly property string osdText:
        root.osdKind === "volume"
            ? (root.volumeMuted ? "Muted" : root.volumeValue + "%")
            : root.brightValue + "%"

    function showOsd(kind) {
        root.osdKind = kind
        root.osdOpen = true
        osdTimer.restart()
    }

    Timer {
        id: osdTimer

        interval: 1500

        onTriggered: root.osdOpen = false
    }

    // lee todos los backlight; si uno cambia, muestra ese
    Process {
        id: brightProc

        command: [
            "sh", "-c",
            'for d in /sys/class/backlight/*; do '
            + '[ -r "$d/brightness" ] || continue; '
            + 'echo "$(basename "$d") $(cat "$d/brightness") $(cat "$d/max_brightness")"; '
            + 'done'
        ]

        stdout: SplitParser {
            onRead: data => {
                var p = data.trim().split(" ")

                if (p.length < 3)
                    return

                var cur = parseInt(p[1])
                var max = parseInt(p[2])

                if (isNaN(cur) || isNaN(max) || max <= 0)
                    return

                var pct = Math.round(cur / max * 100)
                var prev = root.brightPrev[p[0]]

                root.hasBacklight = true
                root.brightPrev[p[0]] = pct

                if (prev === undefined) {
                    root.brightValue = pct
                } else if (prev !== pct) {
                    root.brightValue = pct
                    root.showOsd("brightness")
                }
            }
        }
    }

    // sin pantalla con backlight (PC de escritorio) casi no consulta
    Timer {
        interval: root.hasBacklight ? 250 : 10000
        running: true
        repeat: true
        triggeredOnStart: true

        onTriggered: {
            if (!brightProc.running)
                brightProc.running = true
        }
    }

    // =========================================================
    // BATERIA (solo se muestra si existe una)
    // =========================================================

    property string batteryText: ""
    property bool hasBattery: false
    property int batteryPercent: 100

    Process {
        id: batteryProcess

        command: [
            "sh",
            "-c",
            "for f in /sys/class/power_supply/BAT*/capacity; do cat \"$f\"; break; done"
        ]

        stdout: SplitParser {
            onRead: data => {
                var percentage = parseInt(data.trim())

                if (!isNaN(percentage)) {
                    var icon

                    if (percentage >= 90)
                        icon = "\uf240"
                    else if (percentage >= 60)
                        icon = "\uf241"
                    else if (percentage >= 30)
                        icon = "\uf242"
                    else if (percentage >= 10)
                        icon = "\uf243"
                    else
                        icon = "\uf244"

                    root.hasBattery = true
                    root.batteryPercent = percentage
                    root.batteryText = icon + " " + percentage + "%"
                }
            }
        }
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true

        onTriggered: batteryProcess.running = true
    }

    // =========================================================
    // CLIMA (wttr.in con las coordenadas de Manzanares, Caldas; si falla, se oculta)
    // =========================================================

    property string weatherText: ""

    Process {
        id: weatherProc

        command: ["curl", "-s", "-m", "10", "https://wttr.in/5.2539,-75.1539?format=%C+%t&lang=es"]

        stdout: StdioCollector {
            onStreamFinished: {
                var t = this.text.trim()

                if (t.length > 0 && t.length < 40
                        && t.indexOf("Unknown") < 0
                        && t.indexOf("<") < 0
                        && t.indexOf("rror") < 0)
                    root.weatherText = t
            }
        }
    }

    Timer {
        interval: 1200000
        running: true
        repeat: true
        triggeredOnStart: true

        onTriggered: {
            if (!weatherProc.running)
                weatherProc.running = true
        }
    }

    // =========================================================
    // NOTIFICACIONES
    // Quickshell hace de servidor de notificaciones (como mako/dunst).
    // Cada aviso sale como tarjeta flotante unos segundos y queda en
    // el historial (boton de campana en la barra).
    //   click en la campana = historial, click derecho = No molestar
    // Prueba: notify-send "Hola" "Esto es una prueba"
    // =========================================================

    // El historial se puede ver en DOS sitios:
    //  - panel flotante bajo la barra (campana de la barra)
    //  - seccion dentro de la sidebar (boton de campana de su tira lateral)
    property bool notifPopupOpen: false

    readonly property bool notifVisible:
        root.notifPopupOpen || (root.sidebarOpen && root.showNotifs)

    // al ver el historial, todo queda como leido
    onNotifVisibleChanged: {
        if (root.notifVisible)
            root.markAllRead()
    }

    property string notifPopupFilter: ""

    property var notifHistory: []   // las mas nuevas primero (maximo 100)
    property var toasts: []         // avisos flotantes visibles (maximo 4)
    property int notifSeq: 0
    property string notifFilter: ""

    readonly property int unreadCount: {
        var n = 0

        for (var i = 0; i < root.notifHistory.length; i++) {
            if (!root.notifHistory[i].read)
                n++
        }

        return n
    }

    NotificationServer {
        id: notifServer

        bodySupported: true
        bodyMarkupSupported: false
        imageSupported: true
        actionsSupported: false

        onNotification: notification => root.pushNotification(notification)
    }

    function pushNotification(n) {
        root.notifSeq++

        var uid = root.notifSeq
        var critical = Number(n.urgency) >= 2

        var rec = {
            uid: uid,
            app: n.appName ? n.appName : "Notification",
            icon: n.appIcon ? n.appIcon : "",
            image: n.image ? n.image : "",
            summary: n.summary ? n.summary : "",
            body: n.body ? n.body : "",
            critical: critical,
            time: Date.now(),
            read: root.notifVisible
        }

        var h = root.notifHistory.slice()
        h.unshift(rec)

        if (h.length > 100)
            h.length = 100

        root.notifHistory = h

        // con "No molestar" solo queda en el historial
        if (root.dnd)
            return

        // hay que marcarla como "tracked" para poder cerrarla despues
        n.tracked = true

        var secs = n.expireTimeout > 0 ? n.expireTimeout : (critical ? 15 : 6)

        var toast = {
            uid: uid,
            app: rec.app,
            icon: rec.icon,
            image: rec.image,
            summary: rec.summary,
            body: rec.body,
            critical: critical,
            time: rec.time,
            until: Date.now() + secs * 1000,
            ref: n
        }

        // si la app la cierra por su cuenta, se quita el aviso
        try {
            n.closed.connect(function() { root.dropToast(uid) })
        } catch (e) {
            console.log("[qs] no se pudo escuchar closed: " + e)
        }

        var t = root.toasts.slice()
        t.unshift(toast)

        // maximo 4 avisos a la vez: el mas viejo se cierra
        if (t.length > 4) {
            var old = t.pop()
            root.releaseRef(old.ref, false)
        }

        root.toasts = t
    }

    function releaseRef(ref, dismissed) {
        if (!ref)
            return

        try {
            if (dismissed)
                ref.dismiss()
            else
                ref.expire()
        } catch (e) {
            // ya estaba cerrada
        }
    }

    // quita el aviso de la pantalla sin tocar el objeto (ya esta cerrado)
    function dropToast(uid) {
        var t = []

        for (var i = 0; i < root.toasts.length; i++) {
            if (root.toasts[i].uid !== uid)
                t.push(root.toasts[i])
        }

        root.toasts = t
    }

    // quita el aviso y cierra la notificacion (dismissed = lo cerro el usuario)
    function removeToast(uid, dismissed) {
        var t = []

        for (var i = 0; i < root.toasts.length; i++) {
            if (root.toasts[i].uid === uid)
                root.releaseRef(root.toasts[i].ref, dismissed)
            else
                t.push(root.toasts[i])
        }

        root.toasts = t
    }

    function clearToasts() {
        for (var i = 0; i < root.toasts.length; i++)
            root.releaseRef(root.toasts[i].ref, true)

        root.toasts = []
    }

    function markAllRead() {
        var h = []

        for (var i = 0; i < root.notifHistory.length; i++) {
            var r = root.notifHistory[i]

            h.push({
                uid: r.uid, app: r.app, icon: r.icon, image: r.image,
                summary: r.summary, body: r.body, critical: r.critical,
                time: r.time, read: true
            })
        }

        root.notifHistory = h
    }

    function removeHistory(uid) {
        var h = []

        for (var i = 0; i < root.notifHistory.length; i++) {
            if (root.notifHistory[i].uid !== uid)
                h.push(root.notifHistory[i])
        }

        root.notifHistory = h
    }

    function clearNotifications() {
        root.clearToasts()
        root.notifHistory = []
    }

    // campana de la barra / atajo: abre o cierra el panel flotante
    function toggleNotifPanel() {
        root.notifPopupOpen = !root.notifPopupOpen
    }

    function toggleDnd() {
        root.dnd = !root.dnd

        if (root.dnd)
            root.clearToasts()

        saveTimer.restart()
    }

    function shownNotifs(list, filter) {
        var q = filter.trim().toLowerCase()

        if (q === "")
            return list

        var out = []

        for (var i = 0; i < list.length; i++) {
            var r = list[i]

            if ((r.app + " " + r.summary + " " + r.body).toLowerCase().indexOf(q) >= 0)
                out.push(r)
        }

        return out
    }

    function notifIconSource(icon) {
        if (!icon || icon === "")
            return Quickshell.iconPath("dialog-information", "application-x-executable")

        if (icon.indexOf("/") === 0)
            return "file://" + icon

        if (icon.indexOf("file://") === 0
                || icon.indexOf("image://") === 0
                || icon.indexOf("http") === 0)
            return icon

        return Quickshell.iconPath(icon, "dialog-information")
    }

    // "now", "5 min", "2 h", "3 d" (se vuelve a calcular cada minuto)
    function fmtAgo(ms, now) {
        var mins = Math.max(0, Math.floor((now.getTime() - ms) / 60000))

        if (mins < 1)
            return "now"

        if (mins < 60)
            return mins + " min"

        if (mins < 1440)
            return Math.floor(mins / 60) + " h"

        return Math.floor(mins / 1440) + " d"
    }

    // cada medio segundo quita los avisos que ya cumplieron su tiempo
    Timer {
        interval: 500
        repeat: true
        running: root.toasts.length > 0

        onTriggered: {
            var now = Date.now()
            var expired = []

            for (var i = 0; i < root.toasts.length; i++) {
                if (root.toasts[i].until <= now)
                    expired.push(root.toasts[i].uid)
            }

            for (var j = 0; j < expired.length; j++)
                root.removeToast(expired[j], false)
        }
    }

    // =========================================================
    // LAUNCHER: DATOS
    // =========================================================

    property var launcherApps: []
    property var filteredLauncherApps: []
    property string launcherHeader: "Applications"

    // El catalogo de apps tarda unos segundos en cargarse tras iniciar sesion
    Timer {
        id: launcherRefreshTimer
        interval: 250
        onTriggered: {
            if (typeof launcherSearch !== "undefined" && launcherSearch)
                root.refreshLauncherApps()
        }
    }

    Connections {
        target: DesktopEntries.applications

        function onValuesChanged() {
            launcherRefreshTimer.restart()
        }
    }

    function refreshLauncherApps() {
        var apps = []

        for (var i = 0; i < DesktopEntries.applications.values.length; i++) {
            var app = DesktopEntries.applications.values[i]

            if (app && app.name && !app.noDisplay) {
                apps.push(app)
            }
        }

        apps.sort(function(a, b) {
            return a.name.localeCompare(b.name, undefined, { sensitivity: "base" })
        })

        root.launcherApps = apps
        root.updateLauncherFilter()
    }

    function updateLauncherFilter() {
        var query = launcherSearch.text.trim().toLowerCase()
        var result = []

        for (var i = 0; i < root.launcherApps.length; i++) {
            var app = root.launcherApps[i]

            var name = app.name ? app.name.toLowerCase() : ""
            var comment = app.comment ? app.comment.toLowerCase() : ""
            var genericName = app.genericName ? app.genericName.toLowerCase() : ""
            var keywords = app.keywords ? app.keywords.join(" ").toLowerCase() : ""
            var categories = app.categories ? app.categories.join(" ").toLowerCase() : ""

            if (
                query === "" ||
                name.includes(query) ||
                comment.includes(query) ||
                genericName.includes(query) ||
                keywords.includes(query) ||
                categories.includes(query)
            ) {
                result.push(app)
            }
        }

        if (query === "") {
            // sin busqueda: las mas usadas primero ("Recent Apps")
            result.sort(function(a, b) {
                var ua = root.appUsage[a.id] || 0
                var ub = root.appUsage[b.id] || 0

                if (ua !== ub)
                    return ub - ua

                return a.name.localeCompare(b.name, undefined, { sensitivity: "base" })
            })

            root.launcherHeader = Object.keys(root.appUsage).length > 0
                ? "Recent Apps"
                : "Applications"
        } else {
            // con busqueda: las que EMPIEZAN con lo escrito primero
            result.sort(function(a, b) {
                var aStarts = a.name.toLowerCase().startsWith(query) ? 0 : 1
                var bStarts = b.name.toLowerCase().startsWith(query) ? 0 : 1

                return aStarts - bStarts
            })

            root.launcherHeader = "Results"
        }

        root.filteredLauncherApps = result

        if (result.length === 0) {
            launcherList.currentIndex = -1
        } else {
            launcherList.currentIndex = Math.max(
                0,
                Math.min(launcherList.currentIndex, result.length - 1)
            )
        }
    }

    function launchSelectedApplication() {
        var index = launcherList.currentIndex

        if (index < 0 || index >= root.filteredLauncherApps.length)
            return

        var app = root.filteredLauncherApps[index]

        if (app) {
            var key = app.id ? app.id : app.name
            var usage = root.appUsage

            usage[key] = (usage[key] || 0) + 1
            root.appUsage = usage
            saveTimer.restart()

            launcherGrab.active = false
            app.execute()
            launcher.visible = false
        }
    }

    // =========================================================
    // POWER MENU: DATOS
    // =========================================================

    readonly property var powerActions: [
        { icon: "\uf011", label: "Shutdown", action: "shutdown", confirm: true,  verb: "Shutting down" },
        { icon: "\uf021", label: "Reboot",   action: "reboot",   confirm: true,  verb: "Rebooting" },
        { icon: "\uf186", label: "Suspend",  action: "suspend",  confirm: false, verb: "Suspending" },
        { icon: "\uf08b", label: "Logout",   action: "logout",   confirm: true,  verb: "Logging out" }
    ]

    readonly property int powerDelay: 5

    property int powerIndex: 0
    property string powerPending: ""
    property string powerPendingVerb: ""
    property int powerCountdown: 0

    function powerActivate(i) {
        var a = root.powerActions[i]

        if (!a)
            return

        // sin confirmacion, o segundo Enter durante la cuenta: ejecuta ya
        if (!a.confirm || root.powerPending === a.action) {
            root.runPowerAction(a.action)
            return
        }

        root.powerPending = a.action
        root.powerPendingVerb = a.verb
        root.powerCountdown = root.powerDelay
    }

    function powerCancel() {
        root.powerPending = ""
        root.powerPendingVerb = ""
        root.powerCountdown = 0
    }

    function runPowerAction(action) {
        root.powerCancel()
        powerGrab.active = false
        powerMenu.visible = false

        if (action === "shutdown") {
            Quickshell.execDetached(["systemctl", "poweroff"])
        } else if (action === "reboot") {
            Quickshell.execDetached(["systemctl", "reboot"])
        } else if (action === "suspend") {
            Quickshell.execDetached(["systemctl", "suspend"])
        } else if (action === "logout") {
            Quickshell.execDetached(["sh", "-c", "loginctl terminate-session \"$XDG_SESSION_ID\""])
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.powerPending !== ""

        onTriggered: {
            root.powerCountdown--

            if (root.powerCountdown <= 0)
                root.runPowerAction(root.powerPending)
        }
    }

    // =========================================================
    // DANBOORU (curl + JSON; las imagenes se guardan en el cache)
    // QML solo muestra archivos locales, asi no depende de https.
    // =========================================================

    // descarga $1 en $2 (si no existe ya). Sale con error si falla.
    readonly property string dlScript:
        'mkdir -p "$(dirname "$2")"; '
        + '[ -s "$2" ] || curl -fsL -m 30 -A "$3" -o "$2" "$1"; '
        + '[ -s "$2" ] || { rm -f "$2"; exit 1; }'

    property bool sidebarOpen: false

    property string sbTags: ""
    property string sbRating: "general"
    property bool sbLoading: false
    property string sbError: ""

    // historial de imagenes de esta sesion (para poder volver atras)
    property var sbPosts: []
    property int sbIndex: 0

    // favoritos (corazon) y modo "ver solo favoritos"
    property var sbFavorites: []
    property bool sbFavMode: false
    property var sbSavedPosts: []
    property int sbSavedIndex: 0

    // imagen ya descargada que se esta mostrando
    property string sbImageFile: ""
    property bool sbImageLoading: false

    property string imgJobId: ""
    property string imgJobPath: ""

    readonly property var sbCurrent:
        (sbPosts.length > 0 && sbIndex >= 0 && sbIndex < sbPosts.length)
            ? sbPosts[sbIndex]
            : null

    // cada vez que cambia la imagen actual: la descarga/muestra y guarda
    onSbCurrentChanged: {
        root.showCurrent()
        saveTimer.restart()
    }

    // proporcion alto/ancho de la imagen actual: la caja de la sidebar
    // se ajusta a ella para no recortar nada (tope 2.2 = muy vertical)
    readonly property real sbRatio: {
        var p = root.sbCurrent

        if (p && p.w > 0 && p.h > 0)
            return Math.min(2.2, p.h / p.w)

        return 1.2
    }

    readonly property var sbRatings: ["general", "sensitive", "questionable", "explicit"]

    function cycleRating() {
        root.exitFavMode()

        var i = root.sbRatings.indexOf(root.sbRating)
        root.sbRating = root.sbRatings[(i + 1) % root.sbRatings.length]
        root.sbPosts = []
        root.sbIndex = 0
        saveTimer.restart()
        root.fetchRandom()
    }

    // Solo numeros = ID de post de Danbooru. Si no, tag(s): imagen al azar.
    function searchTags(text) {
        root.exitFavMode()

        var t = text.trim()

        if (/^[0-9]+$/.test(t)) {
            root.fetchById(t)
            return
        }

        root.sbTags = t
        root.sbPosts = []
        root.sbIndex = 0
        saveTimer.restart()
        root.fetchRandom()
    }

    function fetchById(id) {
        root.exitFavMode()

        root.runDanbooru("https://danbooru.donmai.us/posts/" + id + ".json")
    }

    function fetchRandom() {
        // en modo favoritos, "al azar" salta a otro favorito
        if (root.sbFavMode) {
            if (root.sbPosts.length > 0)
                root.sbIndex = Math.floor(Math.random() * root.sbPosts.length)

            return
        }

        // Sin cuenta: maximo 2 tags en total, y "rating:" cuenta como uno.
        var tags = (root.sbTags.trim() + " rating:" + root.sbRating).trim()

        root.runDanbooru(
            "https://danbooru.donmai.us/posts/random.json?tags="
            + encodeURIComponent(tags)
        )
    }

    function runDanbooru(url) {
        if (danbooruProc.running)
            return

        root.sbLoading = true
        root.sbError = ""

        danbooruProc.command = [
            "curl", "-sL", "-m", "15",
            "-A", root.userAgent,
            "-w", "\n%{http_code}",
            url
        ]

        danbooruProc.running = true
    }

    function handleDanbooru(raw) {
        root.sbLoading = false

        var nl = raw.lastIndexOf("\n")
        var code = parseInt(raw.substring(nl + 1))
        var body = raw.substring(0, nl)

        if (code !== 200) {
            root.sbError = "Error " + (isNaN(code) ? "de red" : code)
                + (code === 422 ? " (maximo 2 tags sin cuenta)" : "")
                + (code === 404 ? " (ese post o tag no existe)" : "")
            return
        }

        try {
            var data = JSON.parse(body)

            if (!Array.isArray(data))
                data = [data]

            var okExt = ["jpg", "jpeg", "png", "webp"]
            var out = []

            for (var i = 0; i < data.length; i++) {
                var p = data[i]

                if (!p || okExt.indexOf(p.file_ext) < 0)
                    continue

                var img = p.large_file_url || p.file_url

                if (!img)
                    continue

                out.push({
                    id: p.id,
                    image: img,
                    ext: p.file_ext,
                    w: p.image_width,
                    h: p.image_height,
                    full: p.file_url || img,
                    page: "https://danbooru.donmai.us/posts/" + p.id
                })
            }

            if (out.length === 0) {
                root.sbError = "Ese post no tiene imagen disponible (video o requiere cuenta)"
                return
            }

            root.sbPosts = root.sbPosts.concat(out)
            root.sbIndex = root.sbPosts.length - 1
        } catch (e) {
            root.sbError = "Respuesta invalida"
        }
    }

    function nextPost() {
        // en favoritos se da la vuelta; si no, al final pide una nueva
        if (root.sbFavMode) {
            if (root.sbPosts.length > 0)
                root.sbIndex = (root.sbIndex + 1) % root.sbPosts.length

            return
        }

        if (root.sbIndex < root.sbPosts.length - 1)
            root.sbIndex++
        else
            root.fetchRandom()
    }

    function prevPost() {
        if (root.sbFavMode) {
            if (root.sbPosts.length > 0)
                root.sbIndex = (root.sbIndex - 1 + root.sbPosts.length) % root.sbPosts.length

            return
        }

        if (root.sbIndex > 0)
            root.sbIndex--
    }

    function isFav(post, list) {
        if (!post)
            return false

        for (var i = 0; i < list.length; i++) {
            if (list[i].id === post.id)
                return true
        }

        return false
    }

    readonly property bool sbCurrentIsFav: root.isFav(root.sbCurrent, root.sbFavorites)

    // corazon: guarda o quita la imagen actual de favoritos
    function toggleFavorite() {
        var p = root.sbCurrent

        if (!p)
            return

        var favs = root.sbFavorites.slice()
        var idx = -1

        for (var i = 0; i < favs.length; i++) {
            if (favs[i].id === p.id)
                idx = i
        }

        if (idx >= 0) {
            favs.splice(idx, 1)
            root.sbFavorites = favs

            // viendo favoritos: tambien sale de la lista en pantalla
            if (root.sbFavMode) {
                var list = root.sbPosts.slice()
                list.splice(root.sbIndex, 1)

                if (list.length === 0) {
                    root.exitFavMode()
                } else {
                    root.sbPosts = list
                    root.sbIndex = Math.min(root.sbIndex, list.length - 1)
                }
            }
        } else {
            favs.push({
                id: p.id,
                image: p.image,
                ext: p.ext,
                w: p.w,
                h: p.h,
                full: p.full,
                page: p.page
            })

            root.sbFavorites = favs
        }

        saveTimer.restart()
    }

    // alterna entre "lo que veia" y "solo mis favoritos"
    function toggleFavMode() {
        if (root.sbFavMode) {
            root.exitFavMode()
            return
        }

        if (root.sbFavorites.length === 0)
            return

        root.sbSavedPosts = root.sbPosts
        root.sbSavedIndex = root.sbIndex
        root.sbFavMode = true
        root.sbPosts = root.sbFavorites.slice()
        root.sbIndex = 0
    }

    function exitFavMode() {
        if (!root.sbFavMode)
            return

        root.sbFavMode = false
        root.sbPosts = root.sbSavedPosts
        root.sbIndex = Math.min(root.sbSavedIndex, Math.max(0, root.sbPosts.length - 1))
    }

    function showCurrent() {
        var post = root.sbCurrent

        if (!post) {
            root.sbImageFile = ""
            return
        }

        // si ya hay una descarga en curso, onExited volvera a llamar aqui
        if (imageProc.running)
            return

        root.sbError = ""
        root.sbImageFile = ""
        root.sbImageLoading = true

        root.imgJobId = String(post.id)
        root.imgJobPath = root.cacheDir + "/post-" + post.id + "." + post.ext

        imageProc.command = [
            "sh", "-c", root.dlScript, "sh",
            post.image, root.imgJobPath, root.userAgent
        ]

        imageProc.running = true
    }

    Process {
        id: danbooruProc

        stdout: StdioCollector {
            onStreamFinished: root.handleDanbooru(this.text)
        }
    }

    Process {
        id: imageProc

        onExited: (exitCode, exitStatus) => {
            root.sbImageLoading = false

            var cur = root.sbCurrent

            if (cur && String(cur.id) === root.imgJobId) {
                if (exitCode === 0)
                    root.sbImageFile = "file://" + root.imgJobPath
                else
                    root.sbError = "No se pudo descargar la imagen"
            } else if (cur) {
                // mientras descargaba, cambiaste de imagen: baja la nueva
                root.showCurrent()
            }
        }
    }

    // =========================================================
    // PORTADA DE SPOTIFY (tambien descargada con curl)
    // =========================================================

    readonly property string coverUrl:
        (root.player && root.player.trackArtUrl)
            ? String(root.player.trackArtUrl)
            : ""

    property string coverFile: ""
    property string coverJobUrl: ""
    property string coverJobPath: ""

    onCoverUrlChanged: root.updateCover()

    function updateCover() {
        var url = root.coverUrl

        if (url === "") {
            root.coverFile = ""
            return
        }

        if (url.indexOf("file://") === 0) {
            root.coverFile = url
            return
        }

        if (coverProc.running)
            return

        var name = url.split("/").pop().replace(/[^A-Za-z0-9_-]/g, "")

        if (name === "")
            name = "cover"

        root.coverJobUrl = url
        root.coverJobPath = root.cacheDir + "/cover-" + name + ".jpg"

        coverProc.command = [
            "sh", "-c", root.dlScript, "sh",
            url, root.coverJobPath, root.userAgent
        ]

        coverProc.running = true
    }

    Process {
        id: coverProc

        onExited: (exitCode, exitStatus) => {
            if (root.coverUrl !== root.coverJobUrl) {
                // cambio la cancion mientras descargaba
                root.updateCover()
                return
            }

            root.coverFile = exitCode === 0
                ? "file://" + root.coverJobPath
                : ""
        }
    }

    // =========================================================
    // USO DE HARDWARE (CPU / RAM / GPU)
    // Solo se consulta mientras la sidebar esta abierta.
    // =========================================================

    // Pon false si no quieres consultar la GPU NVIDIA (en laptops con GPU
    // hibrida, consultarla puede impedir que se "duerma" y gasta bateria).
    readonly property bool hwShowGpu: true

    property real cpuUsage: 0
    property real ramUsage: 0
    property string ramText: "-"
    property real gpuUsage: 0
    property string gpuText: "n/a"

    property real cpuPrevTotal: 0
    property real cpuPrevIdle: 0

    function hwLabel(i) {
        return i === 0 ? "CPU" : (i === 1 ? "RAM" : "GPU")
    }

    function hwValue(i) {
        return i === 0 ? root.cpuUsage : (i === 1 ? root.ramUsage : root.gpuUsage)
    }

    function hwText(i) {
        if (i === 0)
            return Math.round(root.cpuUsage * 100) + "%"

        return i === 1 ? root.ramText : root.gpuText
    }

    function runStats() {
        if (statsProc.running)
            return

        var gpuCmd = root.hwShowGpu
            ? "nvidia-smi --query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu --format=csv,noheader,nounits 2>/dev/null || echo NOGPU"
            : "echo NOGPU"

        statsProc.command = [
            "sh", "-c",
            "head -n1 /proc/stat; "
            + "grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; "
            + gpuCmd
        ]

        statsProc.running = true
    }

    function parseStats(raw) {
        var lines = raw.split("\n")
        var memTotal = 0
        var memAvail = 0

        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim()

            if (line.indexOf("cpu ") === 0) {
                var f = line.split(/\s+/).slice(1).map(Number)
                var idle = f[3] + (f[4] || 0)
                var total = 0

                for (var k = 0; k < 8 && k < f.length; k++)
                    total += f[k]

                if (root.cpuPrevTotal > 0) {
                    var dt = total - root.cpuPrevTotal
                    var di = idle - root.cpuPrevIdle

                    if (dt > 0)
                        root.cpuUsage = Math.max(0, Math.min(1, 1 - di / dt))
                }

                root.cpuPrevTotal = total
                root.cpuPrevIdle = idle

            } else if (line.indexOf("MemTotal:") === 0) {
                memTotal = parseInt(line.split(/\s+/)[1])

            } else if (line.indexOf("MemAvailable:") === 0) {
                memAvail = parseInt(line.split(/\s+/)[1])

            } else if (line === "NOGPU") {
                root.gpuUsage = 0
                root.gpuText = "n/a"

            } else if (/^[0-9]+\s*,/.test(line)) {
                // utilizacion, mem usada, mem total, temperatura
                var g = line.split(",").map(function(x) { return parseFloat(x) })

                root.gpuUsage = Math.max(0, Math.min(1, g[0] / 100))
                root.gpuText = Math.round(g[0]) + "% " + Math.round(g[3]) + "\u00b0C"
            }
        }

        if (memTotal > 0) {
            var used = memTotal - memAvail

            root.ramUsage = Math.max(0, Math.min(1, used / memTotal))
            root.ramText = (used / 1048576).toFixed(1)
                + " / " + (memTotal / 1048576).toFixed(0) + " GiB"
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: root.sidebarOpen && root.showSystem
        triggeredOnStart: true

        onTriggered: root.runStats()
    }

    Process {
        id: statsProc

        stdout: StdioCollector {
            onStreamFinished: root.parseStats(this.text)
        }
    }

    // =========================================================
    // WORKSPACES
    // Siempre se muestran wsMin escritorios (aunque esten vacios).
    // Si usas uno mayor, se van agregando mientras existan.
    // =========================================================

    readonly property int wsMin: 5

    readonly property var wsIds: {
        var list = Hyprland.workspaces.values
        var ids = []

        for (var n = 1; n <= root.wsMin; n++)
            ids.push(n)

        for (var i = 0; i < list.length; i++) {
            var id = list[i].id

            if (id > root.wsMin && ids.indexOf(id) < 0)
                ids.push(id)
        }

        ids.sort(function(a, b) { return a - b })

        return ids
    }

    // el objeto de Hyprland para ese id (null si el escritorio esta vacio
    // y no existe todavia)

    // Al abrir, cerrar o mover una ventana se vuelve a consultar a Hyprland
    Timer {
        id: wsRefreshTimer
        interval: 120
        onTriggered: {
            Hyprland.refreshToplevels()
            Hyprland.refreshWorkspaces()
        }
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            var n = event.name
            if (n === "openwindow" || n === "closewindow"
                    || n === "movewindow" || n === "movewindowv2")
                wsRefreshTimer.restart()
        }
    }

    function wsObject(id) {
        var list = Hyprland.workspaces.values

        for (var i = 0; i < list.length; i++) {
            if (list[i].id === id)
                return list[i]
        }

        return null
    }

    function focusedWsId() {
        var list = Hyprland.workspaces.values

        for (var i = 0; i < list.length; i++) {
            if (list[i].focused)
                return list[i].id
        }

        return -1
    }

    // rueda del mouse: pasa al escritorio anterior (-1) o siguiente (+1),
    // incluyendo los vacios
    function wsStep(dir) {
        var ids = root.wsIds
        var idx = ids.indexOf(root.focusedWsId())

        if (idx < 0)
            return

        var next = idx + dir

        if (next < 0 || next >= ids.length)
            return

        Hyprland.dispatch("workspace " + ids[next])
    }

    // =========================================================
    // WALLPAPERS
    // Pon tus imagenes en ~/Pictures/Wallpapers y abre el selector
    // con Super + W. El elegido se recuerda al reiniciar.
    // =========================================================

    // true  = Quickshell dibuja el fondo (necesitas apagar swww/hyprpaper/etc.)
    // false = usa tu propio programa: se ejecuta wpExternalCmd + la ruta
    readonly property bool wpDraw: true
    readonly property var wpExternalCmd: ["swww", "img"]

    readonly property string wpDir: home + "/Pictures/Wallpapers"
    readonly property int wpCols: 4

    readonly property string wpScanScript:
        'mkdir -p "$1"; '
        + 'find "$1" -maxdepth 1 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" '
        + '-o -iname "*.png" -o -iname "*.webp" -o -iname "*.bmp" \\) | sort -f'

    property bool wpOpen: false
    property var wpFiles: []
    property string wpCurrent: ""
    property string wpFilter: ""

    readonly property var wpShown: root.shownWallpapers(root.wpFiles, root.wpFilter)

    readonly property string wpUrl:
        root.wpCurrent === "" ? "" : root.fileUrl(root.wpCurrent)

    function fileUrl(path) {
        return "file://" + path.split("/").map(function(part) {
            return encodeURIComponent(part)
        }).join("/")
    }

    function baseName(path) {
        return path.split("/").pop()
    }

    function shownWallpapers(list, filter) {
        var q = filter.trim().toLowerCase()

        if (q === "")
            return list

        var out = []

        for (var i = 0; i < list.length; i++) {
            if (root.baseName(list[i]).toLowerCase().indexOf(q) >= 0)
                out.push(list[i])
        }

        return out
    }

    function toggleWallpapers() {
        root.wpOpen = !root.wpOpen
    }

    onWpOpenChanged: {
        if (!root.wpOpen)
            return

        root.wpFilter = ""
        wpFilterField.text = ""

        if (!wpScan.running)
            wpScan.running = true

        Qt.callLater(function() {
            wpFilterField.forceActiveFocus()
            root.wpSelectCurrent()
        })
    }

    function wpSelectCurrent() {
        var i = root.wpShown.indexOf(root.wpCurrent)
        wpGrid.currentIndex = i >= 0 ? i : 0
    }

    // si el wallpaper guardado ya no esta en la carpeta, usa el primero
    function validateWallpaper() {
        // nunca has elegido uno: no se cambia nada solo
        if (root.wpFiles.length === 0 || root.wpCurrent === "")
            return

        if (root.wpFiles.indexOf(root.wpCurrent) < 0) {
            root.wpCurrent = root.wpFiles[0]
            saveTimer.restart()
        }
    }

    function handleWallpaperScan(text) {
        root.wpFiles = text.split("\n").filter(function(line) {
            return line.trim() !== ""
        })

        root.validateWallpaper()

        if (root.wpOpen)
            root.wpSelectCurrent()
    }

    function setWallpaper(path) {
        if (!path)
            return

        root.wpCurrent = path
        saveTimer.restart()

        if (!root.wpDraw)
            Quickshell.execDetached(root.wpExternalCmd.concat([path]))

        root.wpOpen = false
    }

    // busca las imagenes al iniciar (y cada vez que abres el selector)
    Process {
        id: wpScan

        running: true

        command: ["sh", "-c", root.wpScanScript, "sh", root.wpDir]

        stdout: StdioCollector {
            onStreamFinished: root.handleWallpaperScan(this.text)
        }
    }

    // =========================================================
    // BARRA IZQUIERDA (Super + L): visor de Danbooru + calculadora
    // Oculta por defecto. La tira de iconos cambia de pestana.
    // =========================================================

    property bool leftOpen: false
    property string leftTab: "booru"      // "booru" o "calc"

    function toggleLeftbar() {
        root.leftOpen = !root.leftOpen

        if (root.leftOpen)
            root.leftTabEntered()
    }

    function setLeftTab(tab) {
        root.leftTab = tab
        saveTimer.restart()
        root.leftTabEntered()
    }

    function leftTabEntered() {
        if (root.leftTab === "calc") {
            // el campo de la calculadora toma el teclado al instante
            Qt.callLater(function() { calcInput.forceActiveFocus() })
        } else if (root.bvPosts.length === 0 && !root.bvLoading) {
            root.bvFetch()
        }
    }

    // =========================================================
    // VISOR DE DANBOORU (cuadricula tipo ArchEclipse)
    // Click en una imagen = enviarla a la sidebar derecha.
    // Al pasar el mouse: favorito, abrir, copiar URL, wallpaper.
    // =========================================================

    property string bvTags: ""
    property string bvRating: "general"
    property int bvPage: 1
    property int bvLimit: 20
    property int bvCols: 3
    property bool bvLoading: false
    property string bvError: ""
    property string bvStatus: ""

    property var bvPosts: []
    property var bvThumbs: ({})          // id -> ruta de la miniatura ya descargada
    property var bvThumbPending: null
    property string bvWallPath: ""

    readonly property var bvLimits: [12, 20, 30, 40]

    // descarga miniaturas en paralelo (6 a la vez) y avisa cada una que termina
    readonly property string thumbScript: [
        'UA="$1"; DIR="$2"; shift 2',
        'mkdir -p "$DIR"',
        'n=0',
        'while [ $# -ge 3 ]; do',
        '  id="$1"; u="$2"; f="$3"; shift 3',
        '  (',
        '    if [ ! -s "$f" ]; then curl -fsL -m 30 -A "$UA" -o "$f.part" "$u" && mv -f "$f.part" "$f"; fi',
        '    rm -f "$f.part"',
        '    [ -s "$f" ] && echo "$id"',
        '  ) &',
        '  n=$((n+1))',
        '  [ $((n % 6)) -eq 0 ] && wait',
        'done',
        'wait'
    ].join("\n")

    function bvFetch() {
        if (bvProc.running)
            return

        root.bvLoading = true
        root.bvError = ""

        // Sin cuenta: maximo 2 tags en total, y "rating:" cuenta como uno.
        var tags = (root.bvTags.trim() + " rating:" + root.bvRating).trim()

        var url = "https://danbooru.donmai.us/posts.json"
            + "?limit=" + root.bvLimit
            + "&page=" + root.bvPage
            + "&tags=" + encodeURIComponent(tags)

        bvProc.command = [
            "curl", "-sL", "-m", "20",
            "-A", root.userAgent,
            "-w", "\n%{http_code}",
            url
        ]

        bvProc.running = true
    }

    function handleBooru(raw) {
        root.bvLoading = false

        var nl = raw.lastIndexOf("\n")
        var code = parseInt(raw.substring(nl + 1))
        var body = raw.substring(0, nl)

        if (code !== 200) {
            root.bvError = "Error " + (isNaN(code) ? "de red" : code)
                + (code === 422 ? " (maximo 2 tags sin cuenta)" : "")
            return
        }

        try {
            var data = JSON.parse(body)

            if (!Array.isArray(data))
                data = []

            var okExt = ["jpg", "jpeg", "png", "webp"]
            var out = []

            for (var i = 0; i < data.length; i++) {
                var d = data[i]

                if (!d || okExt.indexOf(d.file_ext) < 0)
                    continue

                var img = d.large_file_url || d.file_url
                var th = d.preview_file_url

                if (!img || !th)
                    continue

                out.push({
                    id: d.id,
                    image: img,
                    ext: d.file_ext,
                    w: d.image_width,
                    h: d.image_height,
                    full: d.file_url || img,
                    page: "https://danbooru.donmai.us/posts/" + d.id,
                    thumb: th
                })
            }

            root.bvPosts = out

            if (out.length === 0)
                root.bvError = root.bvPage > 1 ? "No more results" : "No results"
            else
                root.bvDownloadThumbs(out)
        } catch (e) {
            root.bvError = "Respuesta invalida"
        }
    }

    function bvDownloadThumbs(list) {
        root.bvThumbs = ({})
        root.bvThumbPending = list

        // si aun hay una descarga vieja, se detiene y onExited arranca la nueva
        if (bvThumbProc.running) {
            bvThumbProc.running = false
            return
        }

        root.bvStartThumbs()
    }

    function bvStartThumbs() {
        var list = root.bvThumbPending

        if (!list)
            return

        root.bvThumbPending = null

        var args = ["sh", "-c", root.thumbScript, "sh", root.userAgent, root.cacheDir]

        for (var i = 0; i < list.length; i++) {
            args.push(String(list[i].id))
            args.push(list[i].thumb)
            args.push(root.cacheDir + "/thumb-" + list[i].id + ".jpg")
        }

        bvThumbProc.command = args
        bvThumbProc.running = true
    }

    function bvThumbReady(id) {
        if (id === "")
            return

        var t = {}

        for (var k in root.bvThumbs)
            t[k] = root.bvThumbs[k]

        t[id] = root.cacheDir + "/thumb-" + id + ".jpg"
        root.bvThumbs = t
    }

    function bvSearch(text) {
        root.bvTags = text.trim()
        root.bvPage = 1
        saveTimer.restart()
        root.bvFetch()
    }

    function bvCycleRating() {
        var i = root.sbRatings.indexOf(root.bvRating)
        root.bvRating = root.sbRatings[(i + 1) % root.sbRatings.length]
        root.bvPage = 1
        saveTimer.restart()
        root.bvFetch()
    }

    function bvCycleCols() {
        root.bvCols = root.bvCols >= 4 ? 2 : root.bvCols + 1
        saveTimer.restart()
    }

    function bvCycleLimit() {
        var i = root.bvLimits.indexOf(root.bvLimit)
        root.bvLimit = root.bvLimits[(i + 1) % root.bvLimits.length]
        root.bvPage = 1
        saveTimer.restart()
        root.bvFetch()
    }

    function bvNextPage() {
        root.bvPage++
        root.bvFetch()
    }

    function bvPrevPage() {
        if (root.bvPage <= 1)
            return

        root.bvPage--
        root.bvFetch()
    }

    // alto/ancho de la imagen (con tope, para que no haya tiras gigantes)
    function bvRatio(post) {
        if (post && post.w > 0 && post.h > 0)
            return Math.min(2.6, Math.max(0.45, post.h / post.w))

        return 1.2
    }

    // reparte las imagenes en columnas (siempre en la mas corta)
    function bvLayout(posts, cols) {
        var out = []
        var heights = []

        for (var i = 0; i < cols; i++) {
            out.push([])
            heights.push(0)
        }

        for (var j = 0; j < posts.length; j++) {
            var k = 0

            for (var c = 1; c < cols; c++) {
                if (heights[c] < heights[k])
                    k = c
            }

            out[k].push(posts[j])
            heights[k] += root.bvRatio(posts[j]) + 0.05
        }

        return out
    }

    function bvFlash(text) {
        root.bvStatus = text
        bvStatusTimer.restart()
    }

    // click en la imagen: la manda a la sidebar derecha (y la abre)
    function bvPin(post) {
        if (!post)
            return

        root.exitFavMode()

        root.sbPosts = root.sbPosts.concat([{
            id: post.id,
            image: post.image,
            ext: post.ext,
            w: post.w,
            h: post.h,
            full: post.full,
            page: post.page
        }])

        root.sbIndex = root.sbPosts.length - 1

        if (!root.sidebarOpen)
            root.toggleSidebar()

        root.bvFlash("Sent to sidebar")
    }

    function bvToggleFav(post) {
        var favs = root.sbFavorites.slice()
        var idx = -1

        for (var i = 0; i < favs.length; i++) {
            if (favs[i].id === post.id)
                idx = i
        }

        if (idx >= 0) {
            favs.splice(idx, 1)
        } else {
            favs.push({
                id: post.id,
                image: post.image,
                ext: post.ext,
                w: post.w,
                h: post.h,
                full: post.full,
                page: post.page
            })
        }

        root.sbFavorites = favs
        saveTimer.restart()
    }

    // descarga la imagen completa a la carpeta de wallpapers y la pone de fondo
    function bvWallpaper(post) {
        if (bvWallProc.running)
            return

        root.bvWallPath = root.wpDir + "/danbooru-" + post.id + "." + post.ext
        root.bvFlash("Downloading wallpaper...")

        bvWallProc.command = [
            "sh", "-c", root.dlScript, "sh",
            post.full, root.bvWallPath, root.userAgent
        ]

        bvWallProc.running = true
    }

    Timer {
        id: bvStatusTimer

        interval: 2500

        onTriggered: root.bvStatus = ""
    }

    Process {
        id: bvProc

        stdout: StdioCollector {
            onStreamFinished: root.handleBooru(this.text)
        }
    }

    Process {
        id: bvThumbProc

        stdout: SplitParser {
            onRead: data => root.bvThumbReady(data.trim())
        }

        onExited: (exitCode, exitStatus) => {
            if (root.bvThumbPending)
                root.bvStartThumbs()
        }
    }

    Process {
        id: bvWallProc

        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                if (!wpScan.running)
                    wpScan.running = true

                root.setWallpaper(root.bvWallPath)
                root.bvFlash("Wallpaper set")
            } else {
                root.bvFlash("Download failed")
            }
        }
    }

    // =========================================================
    // CALCULADORA
    // Escribe una expresion y Enter. Ejemplos:
    //   2*(3+4)^2      sin(30)      sqrt(2)      5!      10 mod 3
    //   0xFF & 0b1010  1 << 8       ~5           4*GiB    x = 12
    // Operadores que empiezan con + * / % ^ & | usan el ultimo
    // resultado ("ans"). En PROG, ^ es XOR (la potencia es **).
    // =========================================================

    property bool calcDeg: true
    property bool calcProg: false
    property int calcBits: 32             // 8, 16, 32 o 53 (limite exacto de los numeros)
    property real calcAns: 0
    property var calcVars: ({})
    property var calcHistory: []          // la mas nueva primero
    property string calcLive: ""
    property var calcLiveValue: null
    property string calcError: ""
    property int calcRecall: -1
    property bool calcRecalling: false

    readonly property var calcShownValue:
        root.calcLiveValue !== null ? root.calcLiveValue : root.calcAns

    readonly property var calcReserved: [
        "pi", "e", "tau", "phi", "ans",
        "kb", "mb", "gb", "tb", "kib", "mib", "gib", "tib",
        "sin", "cos", "tan", "asin", "acos", "atan", "sinh", "cosh", "tanh",
        "sqrt", "cbrt", "abs", "log", "ln", "log2", "exp", "floor", "ceil",
        "round", "trunc", "sign", "fact", "pow", "mod", "gcd", "lcm", "min",
        "max", "hypot", "deg", "rad", "and", "or", "xor", "not", "shl", "shr"
    ]

    onCalcDegChanged: root.calcRefresh(calcInput.text)
    onCalcProgChanged: root.calcRefresh(calcInput.text)
    onCalcBitsChanged: root.calcRefresh(calcInput.text)

    function calcEval(src, vars) {
        var deg = root.calcDeg
        var prog = root.calcProg
        var bits = root.calcBits

        var TWO32 = 4294967296
        var M = bits >= 53 ? 9007199254740992 : Math.pow(2, bits)

        // ---------- tokenizar ----------
        var tokens = []
        var i = 0
        var n = src.length

        while (i < n) {
            var c = src.charAt(i)

            if (c === " " || c === "\t") {
                i++
                continue
            }

            var rest = src.substring(i)

            var m = /^(0[xX][0-9a-fA-F_]+|0[bB][01_]+|0[oO][0-7_]+|[0-9][0-9_]*\.?[0-9_]*([eE][+-]?[0-9]+)?|\.[0-9]+([eE][+-]?[0-9]+)?)/.exec(rest)

            if (m) {
                var lit = m[0].replace(/_/g, "")
                var val

                if (/^0[xX]/.test(lit))
                    val = parseInt(lit.substring(2), 16)
                else if (/^0[bB]/.test(lit))
                    val = parseInt(lit.substring(2), 2)
                else if (/^0[oO]/.test(lit))
                    val = parseInt(lit.substring(2), 8)
                else
                    val = parseFloat(lit)

                tokens.push({ t: "num", v: val })
                i += m[0].length
                continue
            }

            m = /^[A-Za-z_][A-Za-z_0-9]*/.exec(rest)

            if (m) {
                tokens.push({ t: "id", v: m[0] })
                i += m[0].length
                continue
            }

            var two = rest.substring(0, 2)

            if (two === "**" || two === "<<" || two === ">>") {
                tokens.push({ t: "op", v: two })
                i += 2
                continue
            }

            if ("+-*/%^&|~!(),".indexOf(c) >= 0) {
                tokens.push({ t: "op", v: c })
                i++
                continue
            }

            throw "Unexpected '" + c + "'"
        }

        if (tokens.length === 0)
            throw "Empty expression"

        // ---------- utilidades ----------
        var p = 0
        var WORDOPS = ["and", "or", "xor", "not", "mod", "shl", "shr"]

        function peek() {
            return p < tokens.length ? tokens[p] : null
        }

        function isOp(o) {
            var t = peek()
            return t !== null && t.t === "op" && t.v === o
        }

        function isWord(w) {
            var t = peek()
            return t !== null && t.t === "id" && t.v.toLowerCase() === w
        }

        function eat(o) {
            if (isOp(o)) {
                p++
                return true
            }

            return false
        }

        function startsPrimary() {
            var t = peek()

            if (t === null)
                return false

            if (t.t === "num")
                return true

            if (t.t === "op")
                return t.v === "("

            return WORDOPS.indexOf(t.v.toLowerCase()) < 0
        }

        function needInt(v) {
            if (!isFinite(v) || Math.floor(v) !== v)
                throw "Bitwise operations need integers"

            return v
        }

        // entero sin signo en el ancho de palabra elegido (complemento a dos)
        function toUnsigned(v) {
            needInt(v)

            if (v < 0)
                v = v + M

            if (v < 0 || v >= M)
                v = v - Math.floor(v / M) * M

            return v
        }

        function bitop(op, a, b) {
            var x = toUnsigned(a)
            var y = toUnsigned(b)

            var xh = Math.floor(x / TWO32)
            var xl = x - xh * TWO32
            var yh = Math.floor(y / TWO32)
            var yl = y - yh * TWO32

            var rh
            var rl

            if (op === "&") {
                rh = (xh & yh) >>> 0
                rl = (xl & yl) >>> 0
            } else if (op === "|") {
                rh = (xh | yh) >>> 0
                rl = (xl | yl) >>> 0
            } else {
                rh = (xh ^ yh) >>> 0
                rl = (xl ^ yl) >>> 0
            }

            return rh * TWO32 + rl
        }

        function shl(a, b) {
            var x = toUnsigned(a)
            var k = needInt(b)

            if (k < 0 || k > 64)
                throw "Bad shift amount"

            var r = x * Math.pow(2, k)
            return r - Math.floor(r / M) * M
        }

        function shr(a, b) {
            var x = toUnsigned(a)
            var k = needInt(b)

            if (k < 0 || k > 64)
                throw "Bad shift amount"

            return Math.floor(x / Math.pow(2, k))
        }

        function fact(v) {
            needInt(v)

            if (v < 0 || v > 170)
                throw "Factorial needs 0..170"

            var r = 1

            for (var q = 2; q <= v; q++)
                r *= q

            return r
        }

        function gcd(a, b) {
            a = Math.abs(needInt(a))
            b = Math.abs(needInt(b))

            while (b) {
                var t = b
                b = a % b
                a = t
            }

            return a
        }

        function toRad(x) {
            return deg ? x * Math.PI / 180 : x
        }

        function fromRad(x) {
            return deg ? x * 180 / Math.PI : x
        }

        // evita ver 1.2e-16 en lugar de 0 (por ejemplo en sin(180))
        function clean(x) {
            return Math.abs(x) < 1e-14 ? 0 : x
        }

        function f1(fn) {
            return { n: 1, f: function(a) { return fn(a[0]) } }
        }

        function f2(fn) {
            return { n: 2, f: function(a) { return fn(a[0], a[1]) } }
        }

        var F = {
            sin: f1(function(x) { return clean(Math.sin(toRad(x))) }),
            cos: f1(function(x) { return clean(Math.cos(toRad(x))) }),
            tan: f1(function(x) { return clean(Math.tan(toRad(x))) }),
            asin: f1(function(x) { return fromRad(Math.asin(x)) }),
            acos: f1(function(x) { return fromRad(Math.acos(x)) }),
            atan: f1(function(x) { return fromRad(Math.atan(x)) }),
            sinh: f1(Math.sinh),
            cosh: f1(Math.cosh),
            tanh: f1(Math.tanh),
            sqrt: f1(Math.sqrt),
            cbrt: f1(Math.cbrt),
            abs: f1(Math.abs),
            log: f1(Math.log10),
            ln: f1(Math.log),
            log2: f1(Math.log2),
            exp: f1(Math.exp),
            floor: f1(Math.floor),
            ceil: f1(Math.ceil),
            round: f1(Math.round),
            trunc: f1(Math.trunc),
            sign: f1(Math.sign),
            fact: f1(fact),
            deg: f1(function(x) { return x * 180 / Math.PI }),
            rad: f1(function(x) { return x * Math.PI / 180 }),
            pow: f2(Math.pow),
            mod: f2(function(a, b) {
                if (b === 0)
                    throw "Division by zero"

                return a % b
            }),
            gcd: f2(gcd),
            lcm: f2(function(a, b) {
                var g = gcd(a, b)
                return g === 0 ? 0 : Math.abs(a * b) / g
            }),
            min: { n: -1, f: function(a) { return Math.min.apply(null, a) } },
            max: { n: -1, f: function(a) { return Math.max.apply(null, a) } },
            hypot: { n: -1, f: function(a) { return Math.hypot.apply(null, a) } }
        }

        var C = {
            pi: Math.PI,
            e: Math.E,
            tau: 2 * Math.PI,
            phi: (1 + Math.sqrt(5)) / 2,
            ans: root.calcAns,
            KB: 1e3,
            MB: 1e6,
            GB: 1e9,
            TB: 1e12,
            KiB: 1024,
            MiB: 1048576,
            GiB: 1073741824,
            TiB: 1099511627776
        }

        // ---------- gramatica (de menor a mayor precedencia) ----------

        function parseOr() {
            var v = parseXor()

            while (isOp("|") || isWord("or")) {
                p++
                v = bitop("|", v, parseXor())
            }

            return v
        }

        function parseXor() {
            var v = parseAnd()

            while ((prog && isOp("^")) || isWord("xor")) {
                p++
                v = bitop("^", v, parseAnd())
            }

            return v
        }

        function parseAnd() {
            var v = parseShift()

            while (isOp("&") || isWord("and")) {
                p++
                v = bitop("&", v, parseShift())
            }

            return v
        }

        function parseShift() {
            var v = parseAdd()

            while (true) {
                if (isOp("<<") || isWord("shl")) {
                    p++
                    v = shl(v, parseAdd())
                } else if (isOp(">>") || isWord("shr")) {
                    p++
                    v = shr(v, parseAdd())
                } else {
                    break
                }
            }

            return v
        }

        function parseAdd() {
            var v = parseMul()

            while (true) {
                if (isOp("+")) {
                    p++
                    v = v + parseMul()
                } else if (isOp("-")) {
                    p++
                    v = v - parseMul()
                } else {
                    break
                }
            }

            return v
        }

        function parseMul() {
            var v = parseUnary()

            while (true) {
                if (isOp("*")) {
                    p++
                    v = v * parseUnary()
                } else if (isOp("/")) {
                    p++

                    var d = parseUnary()

                    if (d === 0)
                        throw "Division by zero"

                    v = v / d
                } else if (isOp("%") || isWord("mod")) {
                    p++

                    var d2 = parseUnary()

                    if (d2 === 0)
                        throw "Division by zero"

                    v = v % d2
                } else if (startsPrimary()) {
                    // multiplicacion implicita: 2pi, 3(4), 2sin(30)
                    v = v * parseUnary()
                } else {
                    break
                }
            }

            return v
        }

        function parseUnary() {
            if (isOp("-")) {
                p++
                return -parseUnary()
            }

            if (isOp("+")) {
                p++
                return parseUnary()
            }

            if (isOp("~") || isWord("not")) {
                p++
                return M - 1 - toUnsigned(parseUnary())
            }

            return parsePow()
        }

        function parsePow() {
            var base = parsePostfix()

            if (isOp("**") || (!prog && isOp("^"))) {
                p++

                // asociativa a la derecha y deja usar 2^-1
                var ex = parseUnary()
                return Math.pow(base, ex)
            }

            return base
        }

        function parsePostfix() {
            var v = parsePrimary()

            while (isOp("!")) {
                p++
                v = fact(v)
            }

            return v
        }

        function parsePrimary() {
            var t = peek()

            if (t === null)
                throw "Unexpected end"

            if (t.t === "num") {
                p++
                return t.v
            }

            if (t.t === "op" && t.v === "(") {
                p++

                var inner = parseOr()

                if (!eat(")"))
                    throw "Missing )"

                return inner
            }

            if (t.t === "id") {
                p++

                var name = t.v
                var lname = name.toLowerCase()

                if (isOp("(") && F[lname]) {
                    p++

                    var args = []

                    if (!isOp(")")) {
                        args.push(parseOr())

                        while (eat(","))
                            args.push(parseOr())
                    }

                    if (!eat(")"))
                        throw "Missing )"

                    var fn = F[lname]

                    if (fn.n >= 0 && args.length !== fn.n)
                        throw lname + " needs " + fn.n + " argument(s)"

                    if (fn.n < 0 && args.length < 1)
                        throw lname + " needs arguments"

                    return fn.f(args)
                }

                if (F[lname])
                    throw "Use " + lname + "(...)"

                if (vars[name] !== undefined)
                    return vars[name]

                if (C[name] !== undefined)
                    return C[name]

                if (C[lname] !== undefined)
                    return C[lname]

                throw "Unknown: " + name
            }

            throw "Unexpected '" + t.v + "'"
        }

        var result = parseOr()

        if (p < tokens.length)
            throw "Unexpected '" + tokens[p].v + "'"

        return result
    }

    // evalua una linea (con o sin asignacion "x = ..."); store=false = solo vista previa
    function calcRun(src, store) {
        try {
            var text = src.trim()
            var name = ""
            var m = /^([A-Za-z_][A-Za-z_0-9]*)\s*=\s*(.+)$/.exec(text)

            if (m) {
                name = m[1]
                text = m[2]

                if (root.calcReserved.indexOf(name.toLowerCase()) >= 0)
                    return { ok: false, error: "'" + name + "' is reserved" }
            } else if (/^(\*\*|<<|>>|[+*\/%^&|])/.test(text)) {
                // empieza con un operador: usa el ultimo resultado
                text = "ans" + text
            }

            var v = root.calcEval(text, root.calcVars)

            if (typeof v !== "number" || !isFinite(v))
                return { ok: false, error: "Math error" }

            if (store && name !== "") {
                var vars = {}

                for (var k in root.calcVars)
                    vars[k] = root.calcVars[k]

                vars[name] = v
                root.calcVars = vars
            }

            return {
                ok: true,
                value: v,
                expr: (name !== "" ? name + " = " : "") + text
            }
        } catch (e) {
            return { ok: false, error: String(e) }
        }
    }

    function calcFormat(v) {
        if (v === null || v === undefined || typeof v !== "number" || isNaN(v))
            return ""

        if (!isFinite(v))
            return v > 0 ? "Infinity" : "-Infinity"

        var a = Math.abs(v)

        if (Math.floor(v) === v && a < 1e15)
            return String(v)

        if (a !== 0 && (a >= 1e15 || a < 1e-9))
            return v.toExponential(9).replace(/\.?0+e/, "e").replace("e+", "e")

        return String(parseFloat(v.toPrecision(13)))
    }

    // el valor en decimal, hex, octal y binario (para el modo PROG)
    function calcBaseRows(v, bits) {
        if (v === null || v === undefined || typeof v !== "number" || !isFinite(v))
            return []

        if (Math.floor(v) !== v || Math.abs(v) >= 9007199254740992)
            return [{ label: "", text: "integers only", copy: "" }]

        var M = bits >= 53 ? 9007199254740992 : Math.pow(2, bits)
        var u = v < 0 ? v + M : v

        if (u < 0 || u >= M)
            u = u - Math.floor(u / M) * M

        var signed = bits >= 53 ? v : (u >= M / 2 ? u - M : u)
        var hex = u.toString(16).toUpperCase()
        var bin = u.toString(2)
        var minLen = bits >= 53 ? 4 : bits

        while (bin.length < minLen || bin.length % 4 !== 0)
            bin = "0" + bin

        var grouped = bin.replace(/(.{4})(?=.)/g, "$1 ")

        return [
            { label: "DEC", text: String(u), copy: String(u) },
            { label: "SIGNED", text: String(signed), copy: String(signed) },
            { label: "HEX", text: "0x" + hex, copy: "0x" + hex },
            { label: "OCT", text: "0o" + u.toString(8), copy: "0o" + u.toString(8) },
            { label: "BIN", text: grouped, copy: "0b" + bin }
        ]
    }

    // botones del teclado (kind: num, op, fn, hex, clear, back, eq)
    function calcPadModel(prog) {
        var rows = []

        function b(label, text, kind, span) {
            rows.push({ label: label, text: text, kind: kind, span: span || 1 })
        }

        if (prog) {
            b("AND", " & ", "op")
            b("OR", " | ", "op")
            b("XOR", " ^ ", "op")
            b("NOT", "~", "op")
            b("<<", " << ", "op")
            b(">>", " >> ", "op")

            b("A", "A", "hex")
            b("B", "B", "hex")
            b("C", "C", "hex")
            b("D", "D", "hex")
            b("E", "E", "hex")
            b("F", "F", "hex")
        } else {
            b("sin", "sin(", "fn")
            b("cos", "cos(", "fn")
            b("tan", "tan(", "fn")
            b("ln", "ln(", "fn")
            b("log", "log(", "fn")
            b("\u221a", "sqrt(", "fn")

            b("asin", "asin(", "fn")
            b("acos", "acos(", "fn")
            b("atan", "atan(", "fn")
            b("exp", "exp(", "fn")
            b("x^y", "^", "fn")
            b("n!", "!", "fn")
        }

        b("\u03c0", "pi", "fn")
        b("e", "e", "fn")
        b("ans", "ans", "fn")
        b("mod", " mod ", "op")
        b("0x", "0x", "hex")
        b("0b", "0b", "hex")

        b("7", "7", "num")
        b("8", "8", "num")
        b("9", "9", "num")
        b("\u00f7", " / ", "op")
        b("(", "(", "op")
        b(")", ")", "op")

        b("4", "4", "num")
        b("5", "5", "num")
        b("6", "6", "num")
        b("\u00d7", " * ", "op")
        b("C", "", "clear")
        b("DEL", "", "back")

        b("1", "1", "num")
        b("2", "2", "num")
        b("3", "3", "num")
        b("\u2212", " - ", "op")
        b(",", ",", "op")
        b(".", ".", "num")

        b("0", "0", "num")
        b("00", "00", "num")
        b("+", " + ", "op")
        b("=", "", "eq", 3)

        return rows
    }

    function calcRefresh(src) {
        root.calcError = ""

        if (src.trim() === "") {
            root.calcLive = ""
            root.calcLiveValue = null
            return
        }

        var r = root.calcRun(src, false)

        if (r.ok) {
            root.calcLiveValue = r.value
            root.calcLive = root.calcFormat(r.value)
        } else {
            root.calcLiveValue = null
            root.calcLive = ""
        }
    }

    function calcSubmit() {
        var src = calcInput.text.trim()

        if (src === "")
            return

        var r = root.calcRun(src, true)

        if (!r.ok) {
            root.calcError = r.error
            return
        }

        root.calcAns = r.value

        var h = root.calcHistory.slice()

        h.unshift({ expr: r.expr, text: root.calcFormat(r.value), value: r.value })

        if (h.length > 50)
            h.length = 50

        root.calcHistory = h

        root.calcRecalling = true
        calcInput.text = ""
        root.calcRecalling = false
        root.calcRecall = -1

        saveTimer.restart()
    }

    // flechas arriba / abajo: recorre lo que ya escribiste
    function calcRecallStep(dir) {
        if (root.calcHistory.length === 0)
            return

        var idx = Math.max(-1, Math.min(root.calcHistory.length - 1, root.calcRecall + dir))

        root.calcRecall = idx
        root.calcRecalling = true
        calcInput.text = idx >= 0 ? root.calcHistory[idx].expr : ""
        calcInput.cursorPosition = calcInput.text.length
        root.calcRecalling = false
    }

    function calcPress(entry) {
        if (entry.kind === "clear") {
            calcInput.text = ""
            root.calcError = ""
            return
        }

        if (entry.kind === "back") {
            var pos = calcInput.cursorPosition

            if (pos > 0)
                calcInput.remove(pos - 1, pos)

            return
        }

        if (entry.kind === "eq") {
            root.calcSubmit()
            return
        }

        calcInput.insert(calcInput.cursorPosition, entry.text)
        calcInput.forceActiveFocus()
    }

    function calcClearHistory() {
        root.calcHistory = []
        root.calcVars = ({})
        root.calcAns = 0
        saveTimer.restart()
    }

    // =========================================================
    // CALENDARIO + FORMATO DE TIEMPO
    // =========================================================

    property int calYear: new Date().getFullYear()
    property int calMonth: new Date().getMonth()

    readonly property var monthNames: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]

    // la semana empieza en lunes
    readonly property int calOffset:
        (new Date(calYear, calMonth, 1).getDay() + 6) % 7

    function shiftMonth(delta) {
        var d = new Date(root.calYear, root.calMonth + delta, 1)
        root.calYear = d.getFullYear()
        root.calMonth = d.getMonth()
    }

    function goToday() {
        var d = new Date()
        root.calYear = d.getFullYear()
        root.calMonth = d.getMonth()
    }

    function fmtTime(seconds) {
        if (isNaN(seconds) || seconds < 0)
            return "0:00"

        var m = Math.floor(seconds / 60)
        var s = Math.floor(seconds % 60)

        return m + ":" + (s < 10 ? "0" : "") + s
    }

    // =========================================================
    // BARRA SUPERIOR
    // =========================================================

    PanelWindow {
        id: panel

        anchors {
            top: true
            left: true
            right: true
        }

        margins {
            top: 4
            left: 6
            right: 6
        }

        implicitHeight: 30
        color: "transparent"

        // nombre de capa: sirve para reglas de blur/animacion en Hyprland
        WlrLayershell.namespace: "qs-bar"

        // ---------------- IZQUIERDA ----------------

        RowLayout {
            anchors {
                left: parent.left
                verticalCenter: parent.verticalCenter
            }

            spacing: 6

            // Launcher
            Rectangle {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 28

                color: launchArea.containsMouse ? root.surfaceHi : root.bgBar
                radius: root.radius
                border.width: 1
                border.color: root.border

                Text {
                    anchors.centerIn: parent
                    text: "\uf313"
                    color: root.accent

                    font {
                        family: root.fontFamily
                        pixelSize: 16
                    }
                }

                MouseArea {
                    id: launchArea

                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.toggleLauncher()
                }
            }

            // Workspaces (rueda del mouse = cambiar de workspace)
            Rectangle {
                Layout.preferredHeight: 28
                Layout.preferredWidth: wsRow.implicitWidth + 12

                color: root.bgBar
                radius: root.radius
                border.width: 1
                border.color: root.border

                RowLayout {
                    id: wsRow

                    anchors.centerIn: parent
                    spacing: 4

                    Repeater {
                        model: root.wsIds

                        Rectangle {
                            id: wsItem

                            required property var modelData

                            // objeto de Hyprland (null si esta vacio y no existe)
                            readonly property var ws: root.wsObject(modelData)

                            // 3 estados: enfocado / con ventanas / vacio

                            readonly property bool focused: ws ? ws.focused : false
                            readonly property bool urgent: ws ? ws.urgent : false

                            readonly property int topCount:
                                (ws && ws.toplevels && ws.toplevels.values)
                                    ? ws.toplevels.values.length : 0
                            readonly property int ipcCount:
                                (ws && ws.lastIpcObject && ws.lastIpcObject.windows !== undefined)
                                    ? ws.lastIpcObject.windows : 0
                            readonly property bool occupied: Math.max(topCount, ipcCount) > 0

                            Layout.preferredWidth: focused ? 30 : 20
                            Layout.preferredHeight: 20

                            radius: root.radius

                            color: focused
                                ? root.accent
                                : (occupied
                                    ? root.surfaceHi
                                    : (wsArea.containsMouse ? root.surface : "#222222"))

                            Behavior on color {
                                ColorAnimation { duration: 150 }
                            }

                            Text {
                                anchors.centerIn: parent

                                text: wsItem.modelData

                                color: wsItem.focused
                                    ? root.accentText
                                    : (wsItem.occupied ? "white" : "#6a6a6a")

                                font {
                                    family: root.fontFamily
                                    pixelSize: 12
                                }
                            }

                            // puntito de acento: hay ventanas aqui (rojo si hay un aviso urgente)
                            Rectangle {
                                visible: !wsItem.focused && (wsItem.occupied || wsItem.urgent)

                                anchors {
                                    horizontalCenter: parent.horizontalCenter
                                    bottom: parent.bottom
                                    bottomMargin: 2
                                }

                                width: 8
                                height: 2
                                radius: 1

                                color: wsItem.urgent ? root.danger : root.accent
                            }

                            MouseArea {
                                id: wsArea

                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: Hyprland.dispatch("workspace " + wsItem.modelData)
                            }
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton

                    onWheel: wheel => root.wsStep(wheel.angleDelta.y > 0 ? -1 : 1)
                }
            }

            // Musica: click = pausa, click derecho = siguiente
            Rectangle {
                visible: root.player !== null

                Layout.preferredHeight: 28
                Layout.preferredWidth: mediaRow.implicitWidth + 16

                color: root.bgBar
                radius: root.radius
                border.width: 1
                border.color: root.border

                RowLayout {
                    id: mediaRow

                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        text: (root.player && root.player.identity
                               && root.player.identity.toLowerCase().includes("spotify"))
                            ? "\uf1bc"
                            : "\uf001"

                        color: root.accent

                        font {
                            family: root.fontFamily
                            pixelSize: 13
                        }
                    }

                    Text {
                        Layout.maximumWidth: 280

                        text: root.player
                            ? root.player.trackTitle + " \u2014 " + root.player.trackArtist
                            : ""

                        color: "white"
                        elide: Text.ElideRight

                        font {
                            family: root.fontFamily
                            pixelSize: 12
                        }
                    }

                    // visualizador cava
                    Item {
                        Layout.preferredWidth: 126
                        Layout.preferredHeight: 16
                        clip: true

                        Row {
                            anchors.fill: parent
                            spacing: 2

                            Repeater {
                                model: 18

                                Rectangle {
                                    required property int index

                                    width: 5

                                    height: {
                                        if (index >= root.cavaValues.length)
                                            return 2

                                        return Math.max(2, root.cavaValues[index] * parent.height)
                                    }

                                    anchors.bottom: parent.bottom

                                    color: root.accent
                                    opacity: 0.45
                                    radius: 1
                                }
                            }
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton

                    onClicked: mouse => {
                        if (!root.player)
                            return

                        if (mouse.button === Qt.LeftButton)
                            root.player.togglePlaying()
                        else
                            root.player.next()
                    }
                }
            }
        }

        // ---------------- CENTRO ----------------

        RowLayout {
            anchors.centerIn: parent
            spacing: 6

            // Clima
            Rectangle {
                visible: root.weatherText !== ""

                Layout.preferredHeight: 28
                Layout.preferredWidth: weatherLabel.implicitWidth + 20

                color: root.bgBar
                radius: root.radius
                border.width: 1
                border.color: root.border

                Text {
                    id: weatherLabel

                    anchors.centerIn: parent

                    text: "\uf0c2  " + root.weatherText
                    color: "white"

                    font {
                        family: root.fontFamily
                        pixelSize: 12
                    }
                }
            }

            // Hora
            Rectangle {
                Layout.preferredHeight: 28
                Layout.preferredWidth: clockLabel.implicitWidth + 20

                color: root.bgBar
                radius: root.radius
                border.width: 1
                border.color: root.border

                Text {
                    id: clockLabel

                    anchors.centerIn: parent

                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    color: root.accent

                    font {
                        family: root.fontFamily
                        pixelSize: 14
                        bold: true
                    }
                }
            }

            // Fecha
            Rectangle {
                Layout.preferredHeight: 28
                Layout.preferredWidth: dateLabel.implicitWidth + 20

                color: root.bgBar
                radius: root.radius
                border.width: 1
                border.color: root.border

                Text {
                    id: dateLabel

                    anchors.centerIn: parent

                    text: Qt.formatDateTime(clock.date, "ddd d MMM")
                    color: "white"

                    font {
                        family: root.fontFamily
                        pixelSize: 12
                    }
                }
            }
        }

        // ---------------- DERECHA ----------------

        RowLayout {
            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
            }

            spacing: 6

            // Bandeja + volumen + bateria
            Rectangle {
                Layout.preferredHeight: 28
                Layout.preferredWidth: statusRow.implicitWidth + 20

                color: root.bgBar
                radius: root.radius
                border.width: 1
                border.color: root.border

                RowLayout {
                    id: statusRow

                    anchors.centerIn: parent
                    spacing: 12

                    // Bandeja del sistema
                    Repeater {
                        model: SystemTray.items

                        Item {
                            required property var modelData

                            Layout.preferredWidth: 16
                            Layout.preferredHeight: 16

                            Image {
                                anchors.fill: parent
                                source: modelData.icon
                                sourceSize.width: 32
                                sourceSize.height: 32
                            }

                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton | Qt.RightButton

                                onClicked: mouse => {
                                    if (mouse.button === Qt.LeftButton)
                                        modelData.activate()
                                    else
                                        modelData.secondaryActivate()
                                }
                            }
                        }
                    }

                    // Volumen: click = mute, scroll = subir/bajar
                    Text {
                        text: root.volumeText
                        color: root.volumeMuted ? root.textDim : "white"

                        font {
                            family: root.fontFamily
                            pixelSize: 12
                        }

                        MouseArea {
                            anchors.fill: parent

                            onClicked: Quickshell.execDetached([
                                "wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"
                            ])

                            onWheel: wheel => {
                                var arg = wheel.angleDelta.y > 0 ? "5%+" : "5%-"

                                Quickshell.execDetached([
                                    "wpctl", "set-volume", "-l", "1.0",
                                    "@DEFAULT_AUDIO_SINK@", arg
                                ])
                            }
                        }
                    }

                    // Bateria (rojo si baja de 20%)
                    Text {
                        visible: root.hasBattery
                        text: root.batteryText
                        color: root.batteryPercent < 20 ? root.danger : "white"

                        font {
                            family: root.fontFamily
                            pixelSize: 12
                        }
                    }
                }
            }

            // Notificaciones: click = historial, click derecho = No molestar
            Rectangle {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 28

                color: root.notifPopupOpen
                    ? root.accent
                    : (bellArea.containsMouse ? root.surfaceHi : root.bgBar)

                radius: root.radius
                border.width: 1
                border.color: root.border

                Text {
                    anchors.centerIn: parent

                    text: root.dnd ? "\uf1f6" : "\uf0f3"

                    color: root.notifPopupOpen
                        ? root.accentText
                        : (root.dnd ? root.textDim : "white")

                    font {
                        family: root.fontFamily
                        pixelSize: 14
                    }
                }

                // globito con la cantidad de avisos sin leer
                Rectangle {
                    visible: root.unreadCount > 0 && !root.notifPopupOpen

                    anchors {
                        right: parent.right
                        top: parent.top
                        rightMargin: 1
                        topMargin: 1
                    }

                    width: 14
                    height: 14
                    radius: 7
                    color: root.danger

                    Text {
                        anchors.centerIn: parent

                        text: root.unreadCount > 9 ? "9+" : root.unreadCount
                        color: "white"

                        font {
                            family: root.fontFamily
                            pixelSize: 8
                            bold: true
                        }
                    }
                }

                MouseArea {
                    id: bellArea

                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton

                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton)
                            root.toggleDnd()
                        else
                            root.toggleNotifPanel()
                    }
                }
            }

            // Boton sidebar
            Rectangle {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 28

                color: root.sidebarOpen
                    ? root.accent
                    : (sideBtnArea.containsMouse ? root.surfaceHi : root.bgBar)

                radius: root.radius
                border.width: 1
                border.color: root.border

                Text {
                    anchors.centerIn: parent
                    text: "\uf03e"
                    color: root.sidebarOpen ? root.accentText : "white"

                    font {
                        family: root.fontFamily
                        pixelSize: 14
                    }
                }

                MouseArea {
                    id: sideBtnArea

                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.toggleSidebar()
                }
            }

            // Boton power
            Rectangle {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 28

                color: powerBtnArea.containsMouse ? root.surfaceHi : root.bgBar
                radius: root.radius
                border.width: 1
                border.color: root.border

                Text {
                    anchors.centerIn: parent
                    text: "\uf011"
                    color: root.danger

                    font {
                        family: root.fontFamily
                        pixelSize: 14
                    }
                }

                MouseArea {
                    id: powerBtnArea

                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.togglePower()
                }
            }
        }
    }

    // =========================================================
    // LAUNCHER DE APLICACIONES
    // =========================================================

    PopupWindow {
        id: launcher

        anchor.window: panel

        anchor.rect.x: (panel.width - 520) / 2
        anchor.rect.y: panel.height + 8

        implicitWidth: 520
        implicitHeight: 540

        visible: false
        color: "transparent"
        grabFocus: false

        Rectangle {
            anchors.fill: parent

            color: root.bg
            radius: root.radius
            border.color: root.border
            border.width: 1

            FocusScope {
                id: launcherScope

                anchors.fill: parent
                focus: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12

                    spacing: 10

                    TextField {
                        id: launcherSearch

                        Layout.fillWidth: true
                        Layout.preferredHeight: 40

                        placeholderText: "\uf002   Search applications..."

                        color: "white"
                        placeholderTextColor: "#888888"
                        leftPadding: 12

                        font {
                            family: root.fontFamily
                            pixelSize: 14
                        }

                        background: Rectangle {
                            color: root.surface
                            radius: root.radius
                            border.color: launcherSearch.activeFocus ? root.accent : root.border
                            border.width: 1
                        }

                        onTextChanged: root.updateLauncherFilter()

                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Down) {
                                if (launcherList.count > 0) {
                                    launcherList.currentIndex = Math.min(
                                        launcherList.currentIndex + 1,
                                        launcherList.count - 1
                                    )
                                }

                                event.accepted = true

                            } else if (event.key === Qt.Key_Up) {
                                if (launcherList.count > 0) {
                                    launcherList.currentIndex = Math.max(
                                        launcherList.currentIndex - 1,
                                        0
                                    )
                                }

                                event.accepted = true

                            } else if (
                                event.key === Qt.Key_Return ||
                                event.key === Qt.Key_Enter
                            ) {
                                root.launchSelectedApplication()
                                event.accepted = true

                            } else if (event.key === Qt.Key_Escape) {
                                launcher.visible = false
                                event.accepted = true
                            }
                        }
                    }

                    // encabezado de seccion con barrita de acento
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        spacing: 8

                        Rectangle {
                            Layout.preferredWidth: 3
                            Layout.preferredHeight: 14
                            color: root.accent
                            radius: 1
                        }

                        Text {
                            text: root.launcherHeader
                            color: root.accent

                            font {
                                family: root.fontFamily
                                pixelSize: 12
                                bold: true
                            }
                        }
                    }

                    ListView {
                        id: launcherList

                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        clip: true
                        spacing: 2

                        model: root.filteredLauncherApps

                        currentIndex: 0

                        delegate: Rectangle {
                            id: appRow

                            required property var modelData
                            required property int index

                            readonly property bool selected:
                                index === launcherList.currentIndex

                            width: launcherList.width
                            height: 52

                            radius: root.radius
                            color: selected ? root.surfaceHi : "transparent"

                            // barrita lateral en la seleccionada
                            Rectangle {
                                visible: appRow.selected

                                anchors {
                                    left: parent.left
                                    verticalCenter: parent.verticalCenter
                                }

                                width: 3
                                height: 24
                                radius: 1
                                color: root.accent
                            }

                            Image {
                                id: appIcon

                                anchors {
                                    left: parent.left
                                    leftMargin: 14
                                    verticalCenter: parent.verticalCenter
                                }

                                width: 32
                                height: 32

                                sourceSize.width: 64
                                sourceSize.height: 64

                                source: Quickshell.iconPath(
                                    appRow.modelData.icon,
                                    "application-x-executable"
                                )
                            }

                            ColumnLayout {
                                anchors {
                                    left: appIcon.right
                                    leftMargin: 12
                                    right: parent.right
                                    rightMargin: 12
                                    verticalCenter: parent.verticalCenter
                                }

                                spacing: 1

                                Text {
                                    Layout.fillWidth: true

                                    text: appRow.modelData.name
                                    color: "white"
                                    elide: Text.ElideRight

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 13
                                        bold: true
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true

                                    visible: text !== ""

                                    text: appRow.modelData.comment
                                        ? appRow.modelData.comment
                                        : (appRow.modelData.genericName
                                            ? appRow.modelData.genericName
                                            : "")

                                    color: root.textDim
                                    elide: Text.ElideRight

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 11
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true

                                onEntered: launcherList.currentIndex = appRow.index

                                onClicked: {
                                    launcherList.currentIndex = appRow.index
                                    root.launchSelectedApplication()
                                }
                            }
                        }

                        onCurrentIndexChanged: {
                            if (currentIndex >= 0)
                                positionViewAtIndex(currentIndex, ListView.Contain)
                        }
                    }
                }
            }
        }

        onVisibleChanged: {
            if (!visible) {
                root.launcherClosedAt = Date.now()
                launcherGrab.active = false
                return
            }

            root.refreshLauncherApps()

            launcherList.currentIndex = 0
            launcherSearch.text = ""

            Qt.callLater(function() {
                launcherGrab.active = true
                launcherSearch.forceActiveFocus()
            })
        }
    }

    HyprlandFocusGrab {
        id: launcherGrab

        windows: [launcher]
        active: false

        onCleared: {
            if (launcher.visible)
                launcher.visible = false
        }
    }

    // =========================================================
    // POWER MENU
    // Shutdown / Reboot / Logout tienen cuenta regresiva de 5 s
    // (Enter otra vez = ahora, Esc = cancelar). Suspend es directo.
    // =========================================================

    PopupWindow {
        id: powerMenu

        anchor.window: panel

        anchor.rect.x: (panel.width - 380) / 2
        anchor.rect.y: panel.height + 8

        implicitWidth: 380
        implicitHeight: 200

        visible: false
        color: "transparent"
        grabFocus: false

        Rectangle {
            anchors.fill: parent

            color: root.bg
            radius: root.radius
            border.color: root.border
            border.width: 1

            FocusScope {
                id: powerScope

                anchors.fill: parent
                focus: true

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Right || event.key === Qt.Key_Down) {
                        root.powerIndex = Math.min(root.powerIndex + 1, root.powerActions.length - 1)
                        event.accepted = true

                    } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) {
                        root.powerIndex = Math.max(root.powerIndex - 1, 0)
                        event.accepted = true

                    } else if (
                        event.key === Qt.Key_Return ||
                        event.key === Qt.Key_Enter
                    ) {
                        root.powerActivate(root.powerIndex)
                        event.accepted = true

                    } else if (event.key === Qt.Key_Escape) {
                        if (root.powerPending !== "")
                            root.powerCancel()
                        else
                            powerMenu.visible = false

                        event.accepted = true
                    }
                }

                ColumnLayout {
                    anchors {
                        fill: parent
                        margins: 14
                    }

                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: "\uf011   Power"
                            color: "white"

                            font {
                                family: root.fontFamily
                                pixelSize: 14
                                bold: true
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: "Esc to dismiss"
                            color: root.textDim

                            font {
                                family: root.fontFamily
                                pixelSize: 11
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Repeater {
                            model: root.powerActions

                            Rectangle {
                                id: pBtn

                                required property int index
                                required property var modelData

                                readonly property bool selected: index === root.powerIndex

                                Layout.fillWidth: true
                                Layout.preferredHeight: 66

                                radius: root.radius
                                color: selected ? root.accent : root.surface

                                border.width: 1
                                border.color: selected ? root.accent : root.border

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: 4

                                    Text {
                                        Layout.alignment: Qt.AlignHCenter

                                        text: pBtn.modelData.icon
                                        color: pBtn.selected ? root.accentText : "white"

                                        font {
                                            family: root.fontFamily
                                            pixelSize: 20
                                        }
                                    }

                                    Text {
                                        Layout.alignment: Qt.AlignHCenter

                                        text: pBtn.modelData.label
                                        color: pBtn.selected ? root.accentText : root.textDim

                                        font {
                                            family: root.fontFamily
                                            pixelSize: 11
                                        }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true

                                    onEntered: root.powerIndex = pBtn.index

                                    onClicked: {
                                        root.powerIndex = pBtn.index
                                        root.powerActivate(pBtn.index)
                                    }
                                }
                            }
                        }
                    }

                    // cuenta regresiva
                    Text {
                        Layout.fillWidth: true

                        horizontalAlignment: Text.AlignHCenter

                        text: root.powerPending !== ""
                            ? root.powerPendingVerb + " in " + root.powerCountdown
                                + "s  \u2022  Enter = now  \u2022  Esc = cancel"
                            : "Enter to select"

                        color: root.powerPending !== "" ? root.danger : root.textDim

                        font {
                            family: root.fontFamily
                            pixelSize: 11
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 3

                        color: root.surface
                        radius: 1

                        Rectangle {
                            height: parent.height
                            radius: 1
                            color: root.danger

                            width: root.powerPending !== ""
                                ? parent.width * (root.powerDelay - root.powerCountdown) / root.powerDelay
                                : 0

                            Behavior on width {
                                NumberAnimation { duration: 900 }
                            }
                        }
                    }
                }
            }
        }

        onVisibleChanged: {
            if (!visible) {
                root.powerClosedAt = Date.now()
                root.powerCancel()
                powerGrab.active = false
                return
            }

            root.powerIndex = 0
            root.powerCancel()

            Qt.callLater(function() {
                powerGrab.active = true
                powerScope.forceActiveFocus()
            })
        }
    }

    HyprlandFocusGrab {
        id: powerGrab

        windows: [powerMenu]
        active: false

        onCleared: {
            if (powerMenu.visible)
                powerMenu.visible = false
        }
    }

    // =========================================================
    // SIDEBAR DERECHA (Super + R)
    // Imagen de Danbooru, Spotify, calendario y recursos del sistema.
    // La tira de botones de la derecha muestra u oculta cada seccion.
    // exclusionMode Auto = reserva su espacio (no tapa ventanas).
    // =========================================================

    PanelWindow {
        id: sidebar

        visible: root.sidebarOpen

        anchors {
            top: true
            right: true
            bottom: true
        }

        margins {
            top: 2
            right: 6
            bottom: 6
        }

        exclusionMode: ExclusionMode.Auto
        implicitWidth: 296
        color: "transparent"

        WlrLayershell.namespace: "qs-sidebar"

        // permite escribir en el campo al hacer click en el
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        // actualiza la barra de progreso de la cancion
        Timer {
            interval: 1000
            repeat: true

            running: root.sidebarOpen
                && root.showMedia
                && root.player !== null
                && root.player.isPlaying

            onTriggered: {
                if (root.player)
                    root.player.positionChanged()
            }
        }

        Rectangle {
            anchors.fill: parent

            color: root.sidebarBg
            radius: root.radius
            border.color: root.border
            border.width: 1

            RowLayout {
                anchors {
                    fill: parent
                    margins: 8
                }

                spacing: 8

                // ================= CONTENIDO =================

                ColumnLayout {
                    id: sideCol

                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    spacing: 8

                    // ---------- Buscador (ID o tag) + rating ----------
                    RowLayout {
                        visible: root.showImage

                        Layout.fillWidth: true
                        spacing: 6

                        TextField {
                            id: tagField

                            Layout.fillWidth: true
                            Layout.preferredHeight: 28

                            placeholderText: "ID o tag + Enter"

                            color: "white"
                            placeholderTextColor: "#888888"

                            font {
                                family: root.fontFamily
                                pixelSize: 11
                            }

                            background: Rectangle {
                                color: root.sidebarSurface
                                radius: root.radius
                                border.color: tagField.activeFocus ? root.accent : root.border
                                border.width: 1
                            }

                            onAccepted: root.searchTags(text)

                            Keys.onEscapePressed: root.sidebarOpen = false
                        }

                        Rectangle {
                            Layout.preferredWidth: 84
                            Layout.preferredHeight: 28

                            color: root.accent
                            radius: root.radius

                            Text {
                                anchors.centerIn: parent
                                text: root.sbRating
                                color: root.accentText

                                font {
                                    family: root.fontFamily
                                    pixelSize: 10
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: root.cycleRating()
                            }
                        }
                    }

                    // ---------- Imagen ----------
                    // Su altura sigue la proporcion de la imagen (no recorta).
                    Rectangle {
                        visible: root.showImage

                        Layout.fillWidth: true
                        Layout.preferredHeight: sideCol.width * root.sbRatio
                        Layout.minimumHeight: 120

                        color: root.surface
                        radius: root.radius
                        clip: true

                        Image {
                            id: waifuImage

                            anchors.fill: parent

                            source: root.sbImageFile
                            asynchronous: true
                            fillMode: Image.PreserveAspectFit

                            opacity: status === Image.Ready ? 1 : 0

                            Behavior on opacity {
                                NumberAnimation { duration: 200 }
                            }
                        }

                        // mensajes de estado / error
                        Text {
                            anchors.centerIn: parent
                            width: parent.width - 20

                            visible: root.sbLoading
                                || root.sbImageLoading
                                || root.sbError !== ""
                                || waifuImage.status === Image.Error

                            text: {
                                if (root.sbError !== "")
                                    return root.sbError

                                if (waifuImage.status === Image.Error)
                                    return "No se pudo abrir la imagen"

                                return "Cargando..."
                            }

                            color: (root.sbError !== "" || waifuImage.status === Image.Error)
                                ? root.danger
                                : "#aaaaaa"

                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap

                            font {
                                family: root.fontFamily
                                pixelSize: 11
                            }
                        }

                        // ID del post (arriba a la izquierda)
                        Rectangle {
                            visible: root.sbCurrent !== null

                            anchors {
                                left: parent.left
                                top: parent.top
                                margins: 6
                            }

                            width: idLabel.implicitWidth + 12
                            height: 20
                            radius: root.radius
                            color: "#aa000000"

                            Text {
                                id: idLabel

                                anchors.centerIn: parent

                                text: root.sbCurrent ? "#" + root.sbCurrent.id : ""
                                color: "white"

                                font {
                                    family: root.fontFamily
                                    pixelSize: 10
                                }
                            }
                        }

                        // controles sobre la imagen
                        Rectangle {
                            anchors {
                                left: parent.left
                                right: parent.right
                                bottom: parent.bottom
                            }

                            height: 30
                            color: "#aa000000"

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 11

                                // anterior
                                Text {
                                    text: "\uf053"
                                    color: root.sbIndex > 0 ? "white" : "#666666"
                                    font.family: root.fontFamily

                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -6
                                        onClicked: root.prevPost()
                                    }
                                }

                                Text {
                                    text: root.sbPosts.length > 0
                                        ? (root.sbFavMode ? "\uf004 " : "") + (root.sbIndex + 1) + "/" + root.sbPosts.length
                                        : "-"

                                    color: "white"

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 11
                                    }
                                }

                                // siguiente
                                Text {
                                    text: "\uf054"
                                    color: "white"
                                    font.family: root.fontFamily

                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -6
                                        onClicked: root.nextPost()
                                    }
                                }

                                // nueva al azar
                                Text {
                                    text: "\uf074"
                                    color: root.accent
                                    font.family: root.fontFamily

                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -6
                                        onClicked: root.fetchRandom()
                                    }
                                }

                                // abrir post en el navegador
                                Text {
                                    text: "\uf08e"
                                    color: "white"
                                    font.family: root.fontFamily

                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -6

                                        onClicked: {
                                            if (root.sbCurrent)
                                                Quickshell.execDetached(["xdg-open", root.sbCurrent.page])
                                        }
                                    }
                                }

                                // copiar URL de la imagen
                                Text {
                                    text: "\uf0c5"
                                    color: "white"
                                    font.family: root.fontFamily

                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -6

                                        onClicked: {
                                            if (root.sbCurrent)
                                                Quickshell.execDetached(["wl-copy", root.sbCurrent.full])
                                        }
                                    }
                                }

                            // corazon: guardar en favoritos
                            Text {
                                text: root.sbCurrentIsFav ? "\uf004" : "\uf08a"
                                color: root.sbCurrentIsFav ? "#ff7aa8" : "white"
                                font.family: root.fontFamily

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -6
                                    onClicked: root.toggleFavorite()
                                }
                            }

                            // ver solo favoritos
                            Text {
                                text: "\uf02e"
                                color: root.sbFavMode ? root.accent : "white"
                                opacity: (root.sbFavorites.length > 0 || root.sbFavMode) ? 1 : 0.4
                                font.family: root.fontFamily

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -6
                                    onClicked: root.toggleFavMode()
                                }
                            }
                            }
                        }
                    }

                    // ---------- Reproductor (Spotify) ----------
                    Rectangle {
                        visible: root.showMedia

                        Layout.fillWidth: true
                        Layout.preferredHeight: 100
                        Layout.minimumHeight: 100

                        color: root.sidebarSurface
                        radius: root.radius

                        ColumnLayout {
                            anchors {
                                fill: parent
                                margins: 8
                            }

                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                // portada
                                Rectangle {
                                    Layout.preferredWidth: 50
                                    Layout.preferredHeight: 50

                                    color: "#333333"
                                    radius: root.radius
                                    clip: true

                                    Image {
                                        anchors.fill: parent

                                        source: root.coverFile
                                        asynchronous: true
                                        fillMode: Image.PreserveAspectCrop
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        visible: root.coverFile === ""

                                        text: "\uf001"
                                        color: "#666666"

                                        font {
                                            family: root.fontFamily
                                            pixelSize: 20
                                        }
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true

                                        text: root.player
                                            ? root.player.trackTitle
                                            : "Nothing playing"

                                        color: "white"
                                        elide: Text.ElideRight

                                        font {
                                            family: root.fontFamily
                                            pixelSize: 12
                                            bold: true
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true

                                        text: root.player ? root.player.trackArtist : ""

                                        color: root.accent
                                        elide: Text.ElideRight

                                        font {
                                            family: root.fontFamily
                                            pixelSize: 11
                                        }
                                    }
                                }

                                Text {
                                    visible: !!(root.player !== null
                                        && root.player.identity
                                        && root.player.identity.toLowerCase().includes("spotify"))

                                    text: "\uf1bc"
                                    color: "#1db954"

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 16
                                    }
                                }
                            }

                            // barra de progreso (click = saltar a ese punto)
                            Item {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 10

                                Rectangle {
                                    anchors {
                                        left: parent.left
                                        right: parent.right
                                        verticalCenter: parent.verticalCenter
                                    }

                                    height: 4
                                    radius: 2
                                    color: "#444444"

                                    Rectangle {
                                        height: parent.height
                                        radius: 2
                                        color: root.accent

                                        width: (root.player && root.player.length > 0)
                                            ? parent.width * Math.min(1, root.player.position / root.player.length)
                                            : 0
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent

                                    onClicked: mouse => {
                                        if (root.player && root.player.canSeek && root.player.length > 0)
                                            root.player.position = mouse.x / width * root.player.length
                                    }
                                }
                            }

                            // tiempo + controles
                            RowLayout {
                                Layout.fillWidth: true

                                Text {
                                    text: root.player ? root.fmtTime(root.player.position) : "0:00"
                                    color: root.textDim

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 10
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                Text {
                                    text: "\uf048"
                                    color: "white"
                                    font.family: root.fontFamily

                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -6
                                        onClicked: if (root.player) root.player.previous()
                                    }
                                }

                                Text {
                                    Layout.leftMargin: 14
                                    Layout.rightMargin: 14

                                    text: (root.player && root.player.isPlaying) ? "\uf04c" : "\uf04b"
                                    color: root.accent
                                    font.family: root.fontFamily

                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -6
                                        onClicked: if (root.player) root.player.togglePlaying()
                                    }
                                }

                                Text {
                                    text: "\uf051"
                                    color: "white"
                                    font.family: root.fontFamily

                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -6
                                        onClicked: if (root.player) root.player.next()
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                Text {
                                    text: root.player ? root.fmtTime(root.player.length) : "0:00"
                                    color: root.textDim

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 10
                                    }
                                }
                            }
                        }
                    }

                    // ---------- Calendario ----------
                    Rectangle {
                        visible: root.showCalendar

                        Layout.fillWidth: true
                        Layout.preferredHeight: 232
                        Layout.minimumHeight: 232

                        color: root.sidebarSurface
                        radius: root.radius

                        ColumnLayout {
                            anchors {
                                fill: parent
                                margins: 8
                            }

                            spacing: 3

                            // anio anterior, mes anterior, titulo, mes siguiente, anio siguiente
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Text {
                                    text: "\uf100"
                                    color: "white"
                                    font.family: root.fontFamily

                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -6
                                        onClicked: root.shiftMonth(-12)
                                    }
                                }

                                Text {
                                    text: "\uf053"
                                    color: "white"
                                    font.family: root.fontFamily

                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -6
                                        onClicked: root.shiftMonth(-1)
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true

                                    text: root.monthNames[root.calMonth] + " " + root.calYear
                                    color: root.accent
                                    horizontalAlignment: Text.AlignHCenter

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 12
                                        bold: true
                                    }
                                }

                                Text {
                                    text: "\uf054"
                                    color: "white"
                                    font.family: root.fontFamily

                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -6
                                        onClicked: root.shiftMonth(1)
                                    }
                                }

                                Text {
                                    text: "\uf101"
                                    color: "white"
                                    font.family: root.fontFamily

                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -6
                                        onClicked: root.shiftMonth(12)
                                    }
                                }
                            }

                            // fecha de hoy + boton Today
                            RowLayout {
                                Layout.fillWidth: true

                                Text {
                                    text: Qt.formatDate(clock.date, "ddd d MMM yyyy")
                                    color: root.textDim

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 10
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                Rectangle {
                                    Layout.preferredWidth: 44
                                    Layout.preferredHeight: 16

                                    radius: root.radius
                                    color: root.sidebarSurfaceHi

                                    Text {
                                        anchors.centerIn: parent
                                        text: "Today"
                                        color: "white"

                                        font {
                                            family: root.fontFamily
                                            pixelSize: 10
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: root.goToday()
                                    }
                                }
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                columns: 7
                                rowSpacing: 2
                                columnSpacing: 2

                                // cabecera de dias
                                Repeater {
                                    model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                                    Text {
                                        required property string modelData

                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 30

                                        text: modelData
                                        color: root.textDim
                                        horizontalAlignment: Text.AlignHCenter

                                        font {
                                            family: root.fontFamily
                                            pixelSize: 10
                                        }
                                    }
                                }

                                // 6 semanas x 7 dias
                                Repeater {
                                    model: 42

                                    Rectangle {
                                        id: dayCell

                                        required property int index

                                        readonly property var cellDate: new Date(
                                            root.calYear,
                                            root.calMonth,
                                            index - root.calOffset + 1
                                        )

                                        readonly property bool inMonth:
                                            cellDate.getMonth() === root.calMonth

                                        readonly property bool isToday:
                                            cellDate.getFullYear() === clock.date.getFullYear()
                                            && cellDate.getMonth() === clock.date.getMonth()
                                            && cellDate.getDate() === clock.date.getDate()

                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        Layout.preferredWidth: 30

                                        radius: root.radius

                                        color: isToday
                                            ? root.accent
                                            : (inMonth ? root.sidebarSurfaceHi : "transparent")

                                        Text {
                                            anchors.centerIn: parent

                                            text: dayCell.cellDate.getDate()

                                            color: dayCell.isToday
                                                ? root.accentText
                                                : (dayCell.inMonth ? "white" : "#555555")

                                            font {
                                                family: root.fontFamily
                                                pixelSize: 11
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ---------- Recursos del sistema ----------
                    Rectangle {
                        visible: root.showSystem

                        Layout.fillWidth: true
                        Layout.preferredHeight: 100
                        Layout.minimumHeight: 100

                        color: root.sidebarSurface
                        radius: root.radius

                        ColumnLayout {
                            anchors {
                                fill: parent
                                margins: 8
                            }

                            spacing: 6

                            Text {
                                text: "System Resources"
                                color: "white"

                                font {
                                    family: root.fontFamily
                                    pixelSize: 11
                                    bold: true
                                }
                            }

                            Repeater {
                                model: 3

                                RowLayout {
                                    id: hwRow

                                    required property int index

                                    Layout.fillWidth: true
                                    spacing: 6

                                    Text {
                                        Layout.preferredWidth: 28

                                        text: root.hwLabel(hwRow.index)
                                        color: root.accent

                                        font {
                                            family: root.fontFamily
                                            pixelSize: 10
                                            bold: true
                                        }
                                    }

                                    // barra
                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 6

                                        color: "#444444"
                                        radius: 3

                                        Rectangle {
                                            height: parent.height
                                            radius: 3
                                            width: parent.width * root.hwValue(hwRow.index)

                                            color: root.hwValue(hwRow.index) > 0.85
                                                ? root.danger
                                                : root.accent

                                            Behavior on width {
                                                NumberAnimation { duration: 300 }
                                            }
                                        }
                                    }

                                    Text {
                                        Layout.preferredWidth: 82

                                        text: root.hwText(hwRow.index)
                                        color: "white"
                                        horizontalAlignment: Text.AlignRight

                                        font {
                                            family: root.fontFamily
                                            pixelSize: 10
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ---------- Historial de notificaciones ----------
                    Rectangle {
                        visible: root.showNotifs

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: 140

                        color: root.sidebarSurface
                        radius: root.radius

                        ColumnLayout {
                            anchors {
                                fill: parent
                                margins: 8
                            }

                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Text {
                                    text: "Notification History"
                                    color: "white"

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 11
                                        bold: true
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                // No molestar
                                Rectangle {
                                    Layout.preferredWidth: 38
                                    Layout.preferredHeight: 18

                                    radius: root.radius
                                    color: root.dnd ? root.accent : root.sidebarSurfaceHi

                                    Text {
                                        anchors.centerIn: parent
                                        text: "DND"
                                        color: root.dnd ? root.accentText : root.textDim

                                        font {
                                            family: root.fontFamily
                                            pixelSize: 9
                                            bold: true
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: root.toggleDnd()
                                    }
                                }

                                // borrar todo
                                Text {
                                    text: "\uf1f8"
                                    color: "white"
                                    font.family: root.fontFamily

                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -6
                                        onClicked: root.clearNotifications()
                                    }
                                }
                            }

                            TextField {
                                id: notifFilterField

                                Layout.fillWidth: true
                                Layout.preferredHeight: 26

                                placeholderText: "Filter by name or text..."

                                color: "white"
                                placeholderTextColor: "#888888"

                                font {
                                    family: root.fontFamily
                                    pixelSize: 11
                                }

                                background: Rectangle {
                                    color: root.sidebarSurfaceHi
                                    radius: root.radius
                                    border.color: notifFilterField.activeFocus ? root.accent : root.border
                                    border.width: 1
                                }

                                onTextChanged: root.notifFilter = text

                                Keys.onEscapePressed: root.sidebarOpen = false
                            }

                            Text {
                                visible: notifList.count === 0

                                Layout.alignment: Qt.AlignHCenter
                                Layout.topMargin: 14

                                text: root.notifHistory.length === 0 ? "No notifications" : "No results"
                                color: root.textDim

                                font {
                                    family: root.fontFamily
                                    pixelSize: 11
                                }
                            }

                            ListView {
                                id: notifList

                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                clip: true
                                spacing: 4

                                model: root.shownNotifs(root.notifHistory, root.notifFilter)

                                delegate: Rectangle {
                                    id: nItem

                                    required property var modelData

                                    width: notifList.width
                                    height: nRow.implicitHeight + 12

                                    radius: root.radius
                                    color: root.sidebarSurfaceHi

                                    border.width: modelData.critical ? 1 : 0
                                    border.color: root.danger

                                    RowLayout {
                                        id: nRow

                                        anchors {
                                            left: parent.left
                                            right: parent.right
                                            top: parent.top
                                            margins: 6
                                        }

                                        spacing: 6

                                        Item {
                                            Layout.preferredWidth: 26
                                            Layout.preferredHeight: 26
                                            Layout.alignment: Qt.AlignTop

                                            Image {
                                                anchors.fill: parent

                                                source: root.notifIconSource(nItem.modelData.icon)
                                                sourceSize.width: 52
                                                sourceSize.height: 52
                                                fillMode: Image.PreserveAspectFit
                                            }

                                            Image {
                                                anchors.fill: parent

                                                source: nItem.modelData.image
                                                visible: status === Image.Ready
                                                fillMode: Image.PreserveAspectCrop
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1

                                            RowLayout {
                                                Layout.fillWidth: true

                                                Text {
                                                    Layout.fillWidth: true

                                                    text: nItem.modelData.app
                                                    color: root.accent
                                                    elide: Text.ElideRight

                                                    font {
                                                        family: root.fontFamily
                                                        pixelSize: 9
                                                        bold: true
                                                    }
                                                }

                                                Text {
                                                    text: root.fmtAgo(nItem.modelData.time, clock.date)
                                                    color: root.textDim

                                                    font {
                                                        family: root.fontFamily
                                                        pixelSize: 9
                                                    }
                                                }
                                            }

                                            Text {
                                                Layout.fillWidth: true

                                                text: nItem.modelData.summary
                                                visible: text !== ""

                                                color: "white"
                                                textFormat: Text.PlainText
                                                wrapMode: Text.WordWrap
                                                maximumLineCount: 2
                                                elide: Text.ElideRight

                                                font {
                                                    family: root.fontFamily
                                                    pixelSize: 11
                                                    bold: true
                                                }
                                            }

                                            Text {
                                                Layout.fillWidth: true

                                                text: nItem.modelData.body
                                                visible: text !== ""

                                                color: "#cccccc"
                                                textFormat: Text.PlainText
                                                wrapMode: Text.WordWrap
                                                maximumLineCount: 2
                                                elide: Text.ElideRight

                                                font {
                                                    family: root.fontFamily
                                                    pixelSize: 10
                                                }
                                            }
                                        }

                                        // borrar solo este aviso
                                        Text {
                                            Layout.alignment: Qt.AlignTop

                                            text: "\uf00d"
                                            color: root.textDim
                                            font.family: root.fontFamily

                                            MouseArea {
                                                anchors.fill: parent
                                                anchors.margins: -6
                                                onClicked: root.removeHistory(nItem.modelData.uid)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // el espacio sobrante queda abajo (si no hay historial a la vista)
                    Item {
                        visible: !root.showNotifs
                        Layout.fillHeight: true
                    }
                }

                // ================= TIRA DE BOTONES =================

                Rectangle {
                    Layout.preferredWidth: 32
                    Layout.fillHeight: true

                    color: root.sidebarSurface
                    radius: root.radius

                    ColumnLayout {
                        anchors {
                            fill: parent
                            margins: 4
                        }

                        spacing: 4

                        Repeater {
                            model: [
                                { icon: "\uf03e", key: "image" },
                                { icon: "\uf001", key: "media" },
                                { icon: "\uf073", key: "calendar" },
                                { icon: "\uf2db", key: "system" },
                                { icon: "\uf0f3", key: "notifs" }
                            ]

                            Rectangle {
                                id: stripBtn

                                required property var modelData

                                readonly property bool on: root.sectionOn(modelData.key)

                                Layout.fillWidth: true
                                Layout.preferredHeight: 24

                                radius: root.radius

                                color: on
                                    ? root.accent
                                    : (stripArea.containsMouse ? root.sidebarSurfaceHi : "transparent")

                                Text {
                                    anchors.centerIn: parent

                                    text: stripBtn.modelData.icon
                                    color: stripBtn.on ? root.accentText : "white"

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 13
                                    }
                                }

                                // globito de avisos sin leer (solo en la campana)
                                Rectangle {
                                    visible: stripBtn.modelData.key === "notifs"
                                        && root.unreadCount > 0
                                        && !stripBtn.on

                                    anchors {
                                        right: parent.right
                                        top: parent.top
                                        rightMargin: 0
                                        topMargin: 0
                                    }

                                    width: 10
                                    height: 10
                                    radius: 5
                                    color: root.danger
                                }

                                MouseArea {
                                    id: stripArea

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: root.toggleSection(stripBtn.modelData.key)
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }

                        // cerrar
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 24

                            radius: root.radius
                            color: closeArea.containsMouse ? root.sidebarSurfaceHi : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: "\uf00d"
                                color: root.danger

                                font {
                                    family: root.fontFamily
                                    pixelSize: 13
                                }
                            }

                            MouseArea {
                                id: closeArea

                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.sidebarOpen = false
                            }
                        }
                    }
                }
            }
        }
    }

    // =========================================================
    // AVISOS FLOTANTES
    // Aparecen arriba a la derecha (a la izquierda de la sidebar si
    // esta abierta). Click en un aviso = cerrarlo.
    // =========================================================

    PanelWindow {
        id: toastWindow

        visible: root.toasts.length > 0 && !root.dnd

        anchors {
            top: true
            right: true
        }

        margins {
            top: 40
            right: 6 + (root.sidebarOpen ? 302 : 0)
        }

        exclusionMode: ExclusionMode.Ignore
        implicitWidth: 340
        implicitHeight: toastCol.implicitHeight
        color: "transparent"

        WlrLayershell.namespace: "qs-notifications"
        WlrLayershell.layer: WlrLayer.Overlay

        ColumnLayout {
            id: toastCol

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
            }

            spacing: 6

            Repeater {
                model: root.toasts

                Rectangle {
                    id: toastCard

                    required property var modelData

                    Layout.fillWidth: true
                    Layout.preferredHeight: toastRow.implicitHeight + 20

                    color: root.bg
                    radius: root.radius
                    border.width: 1
                    border.color: modelData.critical ? root.danger : root.border

                    NumberAnimation on opacity {
                        from: 0
                        to: 1
                        duration: 180
                    }

                    // barrita de color a la izquierda
                    Rectangle {
                        anchors {
                            left: parent.left
                            top: parent.top
                            bottom: parent.bottom
                            margins: 1
                        }

                        width: 3
                        radius: 1
                        color: toastCard.modelData.critical ? root.danger : root.accent
                    }

                    RowLayout {
                        id: toastRow

                        anchors {
                            left: parent.left
                            right: parent.right
                            verticalCenter: parent.verticalCenter
                            leftMargin: 14
                            rightMargin: 10
                        }

                        spacing: 10

                        // icono de la app (y foto, si el aviso trae una)
                        Item {
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 36
                            Layout.alignment: Qt.AlignTop

                            Image {
                                anchors.fill: parent

                                source: root.notifIconSource(toastCard.modelData.icon)
                                sourceSize.width: 72
                                sourceSize.height: 72
                                fillMode: Image.PreserveAspectFit
                            }

                            Image {
                                anchors.fill: parent

                                source: toastCard.modelData.image
                                visible: status === Image.Ready
                                fillMode: Image.PreserveAspectCrop
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            RowLayout {
                                Layout.fillWidth: true

                                Text {
                                    text: toastCard.modelData.app
                                    color: root.accent
                                    elide: Text.ElideRight

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 10
                                        bold: true
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                Text {
                                    text: root.fmtAgo(toastCard.modelData.time, clock.date)
                                    color: root.textDim

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 10
                                    }
                                }
                            }

                            Text {
                                Layout.fillWidth: true

                                text: toastCard.modelData.summary
                                visible: text !== ""

                                color: "white"
                                textFormat: Text.PlainText
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight

                                font {
                                    family: root.fontFamily
                                    pixelSize: 12
                                    bold: true
                                }
                            }

                            Text {
                                Layout.fillWidth: true

                                text: toastCard.modelData.body
                                visible: text !== ""

                                color: "#cccccc"
                                textFormat: Text.PlainText
                                wrapMode: Text.WordWrap
                                maximumLineCount: 3
                                elide: Text.ElideRight

                                font {
                                    family: root.fontFamily
                                    pixelSize: 11
                                }
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.removeToast(toastCard.modelData.uid, true)
                    }
                }
            }
        }
    }

    // =========================================================
    // HISTORIAL EN PANEL FLOTANTE (campana de la barra)
    // =========================================================

    PanelWindow {
        id: notifPopup

        visible: root.notifPopupOpen

        anchors {
            top: true
            right: true
        }

        margins {
            top: 40
            right: 6 + (root.sidebarOpen ? 302 : 0)
        }

        exclusionMode: ExclusionMode.Ignore
        implicitWidth: 340
        implicitHeight: 520
        color: "transparent"

        WlrLayershell.namespace: "qs-notif-history"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        Rectangle {
            anchors.fill: parent

            color: root.bg
            radius: root.radius
            border.color: root.border
            border.width: 1

            ColumnLayout {
                anchors {
                    fill: parent
                    margins: 10
                }

                spacing: 8

                // cabecera
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "\uf0f3   Notifications"
                        color: "white"

                        font {
                            family: root.fontFamily
                            pixelSize: 13
                            bold: true
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // No molestar
                    Rectangle {
                        Layout.preferredWidth: 46
                        Layout.preferredHeight: 20

                        radius: root.radius
                        color: root.dnd ? root.accent : root.surface

                        Text {
                            anchors.centerIn: parent
                            text: "DND"
                            color: root.dnd ? root.accentText : root.textDim

                            font {
                                family: root.fontFamily
                                pixelSize: 10
                                bold: true
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.toggleDnd()
                        }
                    }

                    // borrar todo
                    Text {
                        text: "\uf1f8"
                        color: "white"
                        font.family: root.fontFamily

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            onClicked: root.clearNotifications()
                        }
                    }

                    // cerrar
                    Text {
                        text: "\uf00d"
                        color: root.danger
                        font.family: root.fontFamily

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            onClicked: root.notifPopupOpen = false
                        }
                    }
                }

                TextField {
                    id: popupFilterField

                    Layout.fillWidth: true
                    Layout.preferredHeight: 28

                    placeholderText: "Filter by name or text..."

                    color: "white"
                    placeholderTextColor: "#888888"

                    font {
                        family: root.fontFamily
                        pixelSize: 11
                    }

                    background: Rectangle {
                        color: root.surface
                        radius: root.radius
                        border.color: popupFilterField.activeFocus ? root.accent : root.border
                        border.width: 1
                    }

                    onTextChanged: root.notifPopupFilter = text

                    Keys.onEscapePressed: root.notifPopupOpen = false
                }

                Text {
                    visible: popupList.count === 0

                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 20

                    text: root.notifHistory.length === 0 ? "No notifications" : "No results"
                    color: root.textDim

                    font {
                        family: root.fontFamily
                        pixelSize: 12
                    }
                }

                ListView {
                    id: popupList

                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    clip: true
                    spacing: 6

                    model: root.shownNotifs(root.notifHistory, root.notifPopupFilter)

                    delegate: Rectangle {
                        id: pItem

                        required property var modelData

                        width: popupList.width
                        height: pRow.implicitHeight + 16

                        radius: root.radius
                        color: root.surface

                        border.width: modelData.critical ? 1 : 0
                        border.color: root.danger

                        RowLayout {
                            id: pRow

                            anchors {
                                left: parent.left
                                right: parent.right
                                top: parent.top
                                margins: 8
                            }

                            spacing: 8

                            Item {
                                Layout.preferredWidth: 30
                                Layout.preferredHeight: 30
                                Layout.alignment: Qt.AlignTop

                                Image {
                                    anchors.fill: parent

                                    source: root.notifIconSource(pItem.modelData.icon)
                                    sourceSize.width: 60
                                    sourceSize.height: 60
                                    fillMode: Image.PreserveAspectFit
                                }

                                Image {
                                    anchors.fill: parent

                                    source: pItem.modelData.image
                                    visible: status === Image.Ready
                                    fillMode: Image.PreserveAspectCrop
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                RowLayout {
                                    Layout.fillWidth: true

                                    Text {
                                        text: pItem.modelData.app
                                        color: root.accent
                                        elide: Text.ElideRight

                                        font {
                                            family: root.fontFamily
                                            pixelSize: 10
                                            bold: true
                                        }
                                    }

                                    Item { Layout.fillWidth: true }

                                    Text {
                                        text: root.fmtAgo(pItem.modelData.time, clock.date)
                                        color: root.textDim

                                        font {
                                            family: root.fontFamily
                                            pixelSize: 10
                                        }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true

                                    text: pItem.modelData.summary
                                    visible: text !== ""

                                    color: "white"
                                    textFormat: Text.PlainText
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 12
                                        bold: true
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true

                                    text: pItem.modelData.body
                                    visible: text !== ""

                                    color: "#cccccc"
                                    textFormat: Text.PlainText
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 3
                                    elide: Text.ElideRight

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 11
                                    }
                                }
                            }

                            // borrar solo este aviso
                            Text {
                                Layout.alignment: Qt.AlignTop

                                text: "\uf00d"
                                color: root.textDim
                                font.family: root.fontFamily

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -6
                                    onClicked: root.removeHistory(pItem.modelData.uid)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // =========================================================
    // FONDO DE PANTALLA (lo dibuja Quickshell, con fundido suave)
    // =========================================================

    Variants {
        model: root.wpDraw ? Quickshell.screens : []

        PanelWindow {
            id: wpWin

            required property var modelData

            screen: modelData

            // sin wallpaper elegido no dibuja nada: tu fondo actual no cambia
            visible: root.wpUrl !== ""

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            exclusionMode: ExclusionMode.Ignore
            color: "#000000"

            WlrLayershell.namespace: "qs-wallpaper"
            WlrLayershell.layer: WlrLayer.Background

            // dos imagenes (A y B): la nueva se carga detras y se funde encima
            property string front: "A"
            property string pending: ""
            property bool hold: false

            function setWall(url) {
                if (url === "")
                    return

                var frontImg = wpWin.front === "A" ? imgA : imgB

                if (frontImg.source.toString() === url)
                    return

                var target = wpWin.front === "A" ? "B" : "A"
                var img = target === "A" ? imgA : imgB

                wpWin.pending = target

                // ya estaba cargada en la imagen de atras: cambia directo
                if (img.source.toString() === url && img.status === Image.Ready) {
                    wpWin.flip(target)
                    return
                }

                img.source = url
            }

            function flip(target) {
                wpWin.pending = ""
                wpWin.hold = true
                wpWin.front = target
                holdTimer.restart()
            }

            Timer {
                id: holdTimer

                interval: 500
                onTriggered: wpWin.hold = false
            }

            Connections {
                target: root

                function onWpUrlChanged() {
                    wpWin.setWall(root.wpUrl)
                }
            }

            Component.onCompleted: wpWin.setWall(root.wpUrl)

            Image {
                id: imgA

                anchors.fill: parent

                asynchronous: true
                cache: false
                fillMode: Image.PreserveAspectCrop

                z: wpWin.front === "A" ? 2 : 1
                opacity: (wpWin.front === "A" || wpWin.hold) ? 1 : 0

                Behavior on opacity {
                    NumberAnimation { duration: 450 }
                }

                onStatusChanged: {
                    if (status === Image.Ready && wpWin.pending === "A")
                        wpWin.flip("A")
                }
            }

            Image {
                id: imgB

                anchors.fill: parent

                asynchronous: true
                cache: false
                fillMode: Image.PreserveAspectCrop

                z: wpWin.front === "B" ? 2 : 1
                opacity: (wpWin.front === "B" || wpWin.hold) ? 1 : 0

                Behavior on opacity {
                    NumberAnimation { duration: 450 }
                }

                onStatusChanged: {
                    if (status === Image.Ready && wpWin.pending === "B")
                        wpWin.flip("B")
                }
            }
        }
    }

    // =========================================================
    // SELECTOR DE WALLPAPERS (Super + W)
    // Flechas = moverse, Enter = elegir, Esc = cerrar, escribe para filtrar.
    // =========================================================

    PanelWindow {
        id: wpSelector

        visible: root.wpOpen

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        exclusionMode: ExclusionMode.Ignore
        color: "transparent"

        WlrLayershell.namespace: "qs-wallpaper-picker"
        WlrLayershell.layer: WlrLayer.Overlay

        WlrLayershell.keyboardFocus: root.wpOpen
            ? WlrKeyboardFocus.Exclusive
            : WlrKeyboardFocus.None

        // fondo oscuro: click fuera de la tarjeta = cerrar
        Rectangle {
            anchors.fill: parent
            color: "#a0000000"

            MouseArea {
                anchors.fill: parent
                onClicked: root.wpOpen = false
            }
        }

        Rectangle {
            id: wpCard

            anchors.centerIn: parent

            width: Math.min(parent.width - 160, 1000)
            height: Math.min(parent.height - 160, 640)

            color: root.bg
            radius: root.radius
            border.color: root.border
            border.width: 1

            // evita que un click dentro de la tarjeta la cierre
            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                anchors {
                    fill: parent
                    margins: 14
                }

                spacing: 10

                // cabecera
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Text {
                        text: "\uf03e   Wallpapers"
                        color: "white"

                        font {
                            family: root.fontFamily
                            pixelSize: 15
                            bold: true
                        }
                    }

                    Text {
                        text: root.wpShown.length + " / " + root.wpFiles.length
                        color: root.textDim

                        font {
                            family: root.fontFamily
                            pixelSize: 11
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: root.wpDir.replace(root.home, "~")
                        color: root.textDim

                        font {
                            family: root.fontFamily
                            pixelSize: 11
                        }
                    }

                    // abrir la carpeta en el explorador de archivos
                    Text {
                        text: "\uf07c"
                        color: root.accent
                        font.family: root.fontFamily

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            onClicked: Quickshell.execDetached(["xdg-open", root.wpDir])
                        }
                    }

                    Text {
                        text: "\uf00d"
                        color: root.danger
                        font.family: root.fontFamily

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            onClicked: root.wpOpen = false
                        }
                    }
                }

                TextField {
                    id: wpFilterField

                    Layout.fillWidth: true
                    Layout.preferredHeight: 32

                    placeholderText: "Filter by name..."

                    color: "white"
                    placeholderTextColor: "#888888"

                    font {
                        family: root.fontFamily
                        pixelSize: 12
                    }

                    background: Rectangle {
                        color: root.surface
                        radius: root.radius
                        border.color: wpFilterField.activeFocus ? root.accent : root.border
                        border.width: 1
                    }

                    onTextChanged: {
                        root.wpFilter = text
                        wpGrid.currentIndex = 0
                    }

                    Keys.onPressed: event => {
                        var n = root.wpShown.length
                        var cur = wpGrid.currentIndex

                        if (event.key === Qt.Key_Right) {
                            if (n > 0)
                                wpGrid.currentIndex = Math.min(cur + 1, n - 1)

                            event.accepted = true

                        } else if (event.key === Qt.Key_Left) {
                            if (n > 0)
                                wpGrid.currentIndex = Math.max(cur - 1, 0)

                            event.accepted = true

                        } else if (event.key === Qt.Key_Down) {
                            if (n > 0)
                                wpGrid.currentIndex = Math.min(cur + root.wpCols, n - 1)

                            event.accepted = true

                        } else if (event.key === Qt.Key_Up) {
                            if (n > 0)
                                wpGrid.currentIndex = Math.max(cur - root.wpCols, 0)

                            event.accepted = true

                        } else if (
                            event.key === Qt.Key_Return ||
                            event.key === Qt.Key_Enter
                        ) {
                            if (cur >= 0 && cur < n)
                                root.setWallpaper(root.wpShown[cur])

                            event.accepted = true

                        } else if (event.key === Qt.Key_Escape) {
                            root.wpOpen = false
                            event.accepted = true
                        }
                    }
                }

                // sin imagenes
                Text {
                    visible: root.wpShown.length === 0

                    Layout.fillWidth: true
                    Layout.topMargin: 30

                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap

                    text: root.wpFiles.length === 0
                        ? "No hay imagenes todavia.\nCopia tus wallpapers (jpg, png, webp) en "
                            + root.wpDir.replace(root.home, "~")
                        : "Ningun wallpaper coincide con el filtro"

                    color: root.textDim

                    font {
                        family: root.fontFamily
                        pixelSize: 12
                    }
                }

                GridView {
                    id: wpGrid

                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    clip: true

                    cellWidth: Math.floor(width / root.wpCols)
                    cellHeight: Math.floor(cellWidth * 9 / 16) + 8

                    model: root.wpShown
                    currentIndex: 0

                    onCurrentIndexChanged: {
                        if (currentIndex >= 0)
                            positionViewAtIndex(currentIndex, GridView.Contain)
                    }

                    delegate: Item {
                        id: wpCell

                        required property var modelData
                        required property int index

                        readonly property bool selected: index === wpGrid.currentIndex
                        readonly property bool isCurrent: modelData === root.wpCurrent

                        width: wpGrid.cellWidth
                        height: wpGrid.cellHeight

                        Rectangle {
                            anchors {
                                fill: parent
                                margins: 4
                            }

                            color: root.surface
                            radius: root.radius
                            clip: true

                            Image {
                                anchors.fill: parent

                                source: root.fileUrl(wpCell.modelData)
                                sourceSize.width: 360
                                asynchronous: true
                                fillMode: Image.PreserveAspectCrop
                            }

                            // marco de la seleccion
                            Rectangle {
                                anchors.fill: parent
                                color: "transparent"
                                radius: root.radius
                                border.width: wpCell.selected ? 2 : 0
                                border.color: root.accent
                            }

                            // nombre del archivo (al seleccionar)
                            Rectangle {
                                visible: wpCell.selected

                                anchors {
                                    left: parent.left
                                    right: parent.right
                                    bottom: parent.bottom
                                }

                                height: 22
                                color: "#bb000000"

                                Text {
                                    anchors {
                                        left: parent.left
                                        right: parent.right
                                        verticalCenter: parent.verticalCenter
                                        leftMargin: 8
                                        rightMargin: 8
                                    }

                                    text: root.baseName(wpCell.modelData)
                                    color: "white"
                                    elide: Text.ElideMiddle

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 10
                                    }
                                }
                            }

                            // marca: es el wallpaper actual
                            Rectangle {
                                visible: wpCell.isCurrent

                                anchors {
                                    right: parent.right
                                    top: parent.top
                                    margins: 6
                                }

                                width: 20
                                height: 20
                                radius: 10
                                color: root.accent

                                Text {
                                    anchors.centerIn: parent
                                    text: "\uf00c"
                                    color: root.accentText

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 10
                                    }
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true

                            onEntered: wpGrid.currentIndex = wpCell.index
                            onClicked: root.setWallpaper(wpCell.modelData)
                        }
                    }
                }
            }
        }
    }

    // =========================================================
    // OSD: VENTANA (abajo al centro)
    // =========================================================

    PanelWindow {
        id: osdWindow

        visible: root.osdOpen

        anchors {
            bottom: true
        }

        margins {
            bottom: 72
        }

        exclusionMode: ExclusionMode.Ignore
        implicitWidth: 280
        implicitHeight: 44
        color: "transparent"

        WlrLayershell.namespace: "qs-osd"
        WlrLayershell.layer: WlrLayer.Overlay

        Rectangle {
            anchors.fill: parent

            color: root.bg
            radius: root.radius
            border.color: root.border
            border.width: 1

            NumberAnimation on opacity {
                from: 0
                to: 1
                duration: 120
            }

            RowLayout {
                anchors {
                    fill: parent
                    leftMargin: 14
                    rightMargin: 14
                }

                spacing: 12

                Text {
                    Layout.preferredWidth: 22

                    text: root.osdIcon
                    color: (root.osdKind === "volume" && root.volumeMuted) ? root.textDim : root.accent
                    horizontalAlignment: Text.AlignHCenter

                    font {
                        family: root.fontFamily
                        pixelSize: 17
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 6

                    radius: 3
                    color: "#444444"

                    Rectangle {
                        height: parent.height
                        radius: 3
                        width: parent.width * root.osdFrac
                        color: root.accent

                        Behavior on width {
                            NumberAnimation { duration: 100 }
                        }
                    }
                }

                Text {
                    Layout.preferredWidth: 48

                    text: root.osdText
                    color: "white"
                    horizontalAlignment: Text.AlignRight

                    font {
                        family: root.fontFamily
                        pixelSize: 12
                        bold: true
                    }
                }
            }
        }
    }

    // =========================================================
    // BARRA IZQUIERDA (Super + L)
    // Mismo diseno que la derecha: tira de iconos para cambiar de
    // pestana (booru / calculadora). Reserva su espacio; si prefieres
    // que flote encima de las ventanas, cambia Auto por Ignore.
    // =========================================================

    PanelWindow {
        id: leftBar

        visible: root.leftOpen

        anchors {
            top: true
            left: true
            bottom: true
        }

        margins {
            top: 2
            left: 6
            bottom: 6
        }

        exclusionMode: ExclusionMode.Auto
        implicitWidth: 420
        color: "transparent"

        WlrLayershell.namespace: "qs-leftbar"

        // la calculadora toma el teclado entero mientras esta abierta
        // (Esc o Super + L la cierran); el booru solo cuando haces click
        WlrLayershell.keyboardFocus: (root.leftOpen && root.leftTab === "calc")
            ? WlrKeyboardFocus.Exclusive
            : WlrKeyboardFocus.OnDemand

        Rectangle {
            anchors.fill: parent

            color: root.sidebarBg
            radius: root.radius
            border.color: root.border
            border.width: 1

            RowLayout {
                anchors {
                    fill: parent
                    margins: 8
                }

                spacing: 8

                // ================= TIRA DE PESTANAS =================

                Rectangle {
                    Layout.preferredWidth: 32
                    Layout.fillHeight: true

                    color: root.sidebarSurface
                    radius: root.radius

                    ColumnLayout {
                        anchors {
                            fill: parent
                            margins: 4
                        }

                        spacing: 4

                        Repeater {
                            model: [
                                { icon: "\uf03e", key: "booru" },
                                { icon: "\uf1ec", key: "calc" }
                            ]

                            Rectangle {
                                id: ltBtn

                                required property var modelData

                                readonly property bool on: root.leftTab === modelData.key

                                Layout.fillWidth: true
                                Layout.preferredHeight: 24

                                radius: root.radius

                                color: on
                                    ? root.accent
                                    : (ltArea.containsMouse ? root.sidebarSurfaceHi : "transparent")

                                Text {
                                    anchors.centerIn: parent

                                    text: ltBtn.modelData.icon
                                    color: ltBtn.on ? root.accentText : "white"

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 13
                                    }
                                }

                                MouseArea {
                                    id: ltArea

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: root.setLeftTab(ltBtn.modelData.key)
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }

                        // cerrar
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 24

                            radius: root.radius
                            color: ltCloseArea.containsMouse ? root.sidebarSurfaceHi : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: "\uf00d"
                                color: root.danger

                                font {
                                    family: root.fontFamily
                                    pixelSize: 13
                                }
                            }

                            MouseArea {
                                id: ltCloseArea

                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.leftOpen = false
                            }
                        }
                    }
                }

                // ================= CONTENIDO =================

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    // ---------------------------------------------
                    // PESTANA: VISOR DE DANBOORU
                    // ---------------------------------------------
                    ColumnLayout {
                        id: bvPane

                        anchors.fill: parent
                        visible: root.leftTab === "booru"
                        spacing: 8

                        // buscador + rating + recargar
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            TextField {
                                id: bvTagField

                                Layout.fillWidth: true
                                Layout.preferredHeight: 28

                                placeholderText: "Tag + Enter (max 2)"

                                color: "white"
                                placeholderTextColor: "#888888"

                                font {
                                    family: root.fontFamily
                                    pixelSize: 11
                                }

                                background: Rectangle {
                                    color: root.sidebarSurface
                                    radius: root.radius
                                    border.color: bvTagField.activeFocus ? root.accent : root.border
                                    border.width: 1
                                }

                                onAccepted: root.bvSearch(text)

                                Keys.onEscapePressed: root.leftOpen = false
                            }

                            Rectangle {
                                Layout.preferredWidth: 84
                                Layout.preferredHeight: 28

                                color: root.accent
                                radius: root.radius

                                Text {
                                    anchors.centerIn: parent
                                    text: root.bvRating
                                    color: root.accentText

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 10
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: root.bvCycleRating()
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: 28
                                Layout.preferredHeight: 28

                                color: root.sidebarSurfaceHi
                                radius: root.radius

                                Text {
                                    anchors.centerIn: parent
                                    text: "\uf021"
                                    color: "white"
                                    font.family: root.fontFamily
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: root.bvFetch()
                                }
                            }
                        }

                        // paginas + columnas + imagenes por pagina
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Rectangle {
                                Layout.preferredWidth: 26
                                Layout.preferredHeight: 22

                                color: root.sidebarSurfaceHi
                                radius: root.radius
                                opacity: root.bvPage > 1 ? 1 : 0.4

                                Text {
                                    anchors.centerIn: parent
                                    text: "\uf053"
                                    color: "white"
                                    font.family: root.fontFamily
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: root.bvPrevPage()
                                }
                            }

                            Text {
                                text: "Page " + root.bvPage
                                color: "white"

                                font {
                                    family: root.fontFamily
                                    pixelSize: 11
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: 26
                                Layout.preferredHeight: 22

                                color: root.sidebarSurfaceHi
                                radius: root.radius

                                Text {
                                    anchors.centerIn: parent
                                    text: "\uf054"
                                    color: "white"
                                    font.family: root.fontFamily
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: root.bvNextPage()
                                }
                            }

                            Item { Layout.fillWidth: true }

                            Rectangle {
                                Layout.preferredWidth: 50
                                Layout.preferredHeight: 22

                                color: root.sidebarSurfaceHi
                                radius: root.radius

                                Text {
                                    anchors.centerIn: parent
                                    text: root.bvCols + " cols"
                                    color: "white"

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 10
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: root.bvCycleCols()
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: 56
                                Layout.preferredHeight: 22

                                color: root.sidebarSurfaceHi
                                radius: root.radius

                                Text {
                                    anchors.centerIn: parent
                                    text: root.bvLimit + " / pg"
                                    color: "white"

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 10
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: root.bvCycleLimit()
                                }
                            }
                        }

                        // estado
                        Text {
                            Layout.fillWidth: true

                            text: root.bvLoading
                                ? "Loading..."
                                : (root.bvError !== ""
                                    ? root.bvError
                                    : (root.bvStatus !== ""
                                        ? root.bvStatus
                                        : "Click = send to sidebar   \u2022   hover for more"))

                            color: root.bvError !== "" ? root.danger : root.textDim
                            elide: Text.ElideRight

                            font {
                                family: root.fontFamily
                                pixelSize: 10
                            }
                        }

                        // cuadricula
                        Flickable {
                            id: bvFlick

                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            clip: true
                            contentWidth: width
                            contentHeight: bvRow.height
                            boundsBehavior: Flickable.StopAtBounds

                            ScrollBar.vertical: ScrollBar { }

                            readonly property real colW: (width - 6 * (root.bvCols - 1)) / root.bvCols

                            Row {
                                id: bvRow

                                spacing: 6

                                Repeater {
                                    model: root.bvLayout(root.bvPosts, root.bvCols)

                                    Column {
                                        id: bvCol

                                        required property var modelData

                                        spacing: 6

                                        Repeater {
                                            model: bvCol.modelData

                                            Rectangle {
                                                id: bvCell

                                                required property var modelData

                                                width: bvFlick.colW
                                                height: Math.round(bvFlick.colW * root.bvRatio(modelData))

                                                color: root.surface
                                                radius: root.radius
                                                clip: true

                                                Image {
                                                    anchors.fill: parent

                                                    source: root.bvThumbs[bvCell.modelData.id]
                                                        ? root.fileUrl(root.bvThumbs[bvCell.modelData.id])
                                                        : ""

                                                    asynchronous: true
                                                    fillMode: Image.PreserveAspectCrop

                                                    opacity: status === Image.Ready ? 1 : 0

                                                    Behavior on opacity {
                                                        NumberAnimation { duration: 150 }
                                                    }
                                                }

                                                HoverHandler {
                                                    id: bvHover
                                                }

                                                // click = enviar a la sidebar derecha
                                                MouseArea {
                                                    anchors.fill: parent
                                                    onClicked: root.bvPin(bvCell.modelData)
                                                }

                                                // acciones al pasar el mouse
                                                Rectangle {
                                                    visible: bvHover.hovered

                                                    anchors {
                                                        left: parent.left
                                                        right: parent.right
                                                        bottom: parent.bottom
                                                    }

                                                    height: 26
                                                    color: "#cc000000"

                                                    RowLayout {
                                                        anchors.centerIn: parent
                                                        spacing: 14

                                                        Text {
                                                            text: root.isFav(bvCell.modelData, root.sbFavorites) ? "\uf004" : "\uf08a"
                                                            color: root.isFav(bvCell.modelData, root.sbFavorites) ? "#ff7aa8" : "white"
                                                            font.family: root.fontFamily

                                                            MouseArea {
                                                                anchors.fill: parent
                                                                anchors.margins: -5
                                                                onClicked: root.bvToggleFav(bvCell.modelData)
                                                            }
                                                        }

                                                        Text {
                                                            text: "\uf08e"
                                                            color: "white"
                                                            font.family: root.fontFamily

                                                            MouseArea {
                                                                anchors.fill: parent
                                                                anchors.margins: -5
                                                                onClicked: Quickshell.execDetached(["xdg-open", bvCell.modelData.page])
                                                            }
                                                        }

                                                        Text {
                                                            text: "\uf0c5"
                                                            color: "white"
                                                            font.family: root.fontFamily

                                                            MouseArea {
                                                                anchors.fill: parent
                                                                anchors.margins: -5

                                                                onClicked: {
                                                                    Quickshell.execDetached(["wl-copy", bvCell.modelData.full])
                                                                    root.bvFlash("URL copied")
                                                                }
                                                            }
                                                        }

                                                        Text {
                                                            text: "\uf03e"
                                                            color: root.accent
                                                            font.family: root.fontFamily

                                                            MouseArea {
                                                                anchors.fill: parent
                                                                anchors.margins: -5
                                                                onClicked: root.bvWallpaper(bvCell.modelData)
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ---------------------------------------------
                    // PESTANA: CALCULADORA
                    // ---------------------------------------------
                    ColumnLayout {
                        id: calcPane

                        anchors.fill: parent
                        visible: root.leftTab === "calc"
                        spacing: 8

                        // modos
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Rectangle {
                                Layout.preferredWidth: 46
                                Layout.preferredHeight: 22

                                radius: root.radius
                                color: root.sidebarSurfaceHi

                                Text {
                                    anchors.centerIn: parent
                                    text: root.calcDeg ? "DEG" : "RAD"
                                    color: root.accent

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 10
                                        bold: true
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        root.calcDeg = !root.calcDeg
                                        saveTimer.restart()
                                    }
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: 52
                                Layout.preferredHeight: 22

                                radius: root.radius
                                color: root.calcProg ? root.accent : root.sidebarSurfaceHi

                                Text {
                                    anchors.centerIn: parent
                                    text: root.calcProg ? "PROG" : "SCI"
                                    color: root.calcProg ? root.accentText : "white"

                                    font {
                                        family: root.fontFamily
                                        pixelSize: 10
                                        bold: true
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        root.calcProg = !root.calcProg
                                        saveTimer.restart()
                                    }
                                }
                            }

                            // ancho de palabra (solo en PROG)
                            Repeater {
                                model: root.calcProg ? [8, 16, 32, 53] : []

                                Rectangle {
                                    id: bitChip

                                    required property var modelData

                                    Layout.preferredWidth: 30
                                    Layout.preferredHeight: 22

                                    radius: root.radius
                                    color: root.calcBits === modelData ? root.accent : root.sidebarSurfaceHi

                                    Text {
                                        anchors.centerIn: parent
                                        text: bitChip.modelData
                                        color: root.calcBits === bitChip.modelData ? root.accentText : "white"

                                        font {
                                            family: root.fontFamily
                                            pixelSize: 10
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: {
                                            root.calcBits = bitChip.modelData
                                            saveTimer.restart()
                                        }
                                    }
                                }
                            }

                            Item { Layout.fillWidth: true }

                            // borrar historial y variables
                            Text {
                                visible: root.calcHistory.length > 0

                                text: "\uf1f8"
                                color: "white"
                                font.family: root.fontFamily

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -6
                                    onClicked: root.calcClearHistory()
                                }
                            }
                        }

                        // historial (lo mas nuevo abajo, junto al campo)
                        ListView {
                            id: calcList

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 60

                            clip: true
                            spacing: 6
                            verticalLayoutDirection: ListView.BottomToTop

                            model: root.calcHistory

                            delegate: Item {
                                id: hItem

                                required property var modelData

                                width: calcList.width
                                height: hCol.implicitHeight

                                ColumnLayout {
                                    id: hCol

                                    anchors {
                                        left: parent.left
                                        right: parent.right
                                    }

                                    spacing: 0

                                    Text {
                                        Layout.fillWidth: true

                                        text: hItem.modelData.expr
                                        color: root.textDim
                                        horizontalAlignment: Text.AlignRight
                                        elide: Text.ElideLeft

                                        font {
                                            family: root.fontFamily
                                            pixelSize: 11
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true

                                        text: hItem.modelData.text
                                        color: "white"
                                        horizontalAlignment: Text.AlignRight
                                        elide: Text.ElideLeft

                                        font {
                                            family: root.fontFamily
                                            pixelSize: 16
                                            bold: true
                                        }
                                    }
                                }

                                // click = poner el resultado en el campo; click derecho = copiarlo
                                MouseArea {
                                    anchors.fill: parent
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton

                                    onClicked: mouse => {
                                        if (mouse.button === Qt.RightButton) {
                                            Quickshell.execDetached(["wl-copy", hItem.modelData.text])
                                        } else {
                                            calcInput.insert(calcInput.cursorPosition, hItem.modelData.text)
                                            calcInput.forceActiveFocus()
                                        }
                                    }
                                }
                            }

                            // ayuda cuando aun no hay nada
                            Text {
                                visible: root.calcHistory.length === 0

                                anchors.centerIn: parent
                                width: parent.width - 20

                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.WordWrap

                                text: "Type an expression and press Enter\n\n"
                                    + "2*(3+4)^2   sin(30)   5!\n"
                                    + "0xFF & 0b1010   1 << 8   4*GiB\n"
                                    + "x = 12   then   x*2\n\n"
                                    + "Up/Down = previous lines"

                                color: root.textDim

                                font {
                                    family: root.fontFamily
                                    pixelSize: 11
                                }
                            }
                        }

                        // campo de entrada
                        TextField {
                            id: calcInput

                            Layout.fillWidth: true
                            Layout.preferredHeight: 38

                            placeholderText: "expression..."

                            color: "white"
                            placeholderTextColor: "#888888"
                            selectByMouse: true

                            font {
                                family: root.fontFamily
                                pixelSize: 15
                            }

                            background: Rectangle {
                                color: root.sidebarSurface
                                radius: root.radius
                                border.color: calcInput.activeFocus ? root.accent : root.border
                                border.width: 1
                            }

                            onTextChanged: {
                                if (!root.calcRecalling)
                                    root.calcRecall = -1

                                root.calcRefresh(text)
                            }

                            onAccepted: root.calcSubmit()

                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Up) {
                                    root.calcRecallStep(1)
                                    event.accepted = true

                                } else if (event.key === Qt.Key_Down) {
                                    root.calcRecallStep(-1)
                                    event.accepted = true

                                } else if (event.key === Qt.Key_Escape) {
                                    root.leftOpen = false
                                    event.accepted = true
                                }
                            }
                        }

                        // resultado en vivo / error
                        Text {
                            Layout.fillWidth: true

                            horizontalAlignment: Text.AlignRight

                            text: root.calcError !== ""
                                ? root.calcError
                                : (root.calcLive !== "" ? "= " + root.calcLive : " ")

                            color: root.calcError !== "" ? root.danger : root.accent
                            elide: Text.ElideLeft

                            font {
                                family: root.fontFamily
                                pixelSize: 13
                                bold: true
                            }
                        }

                        // conversiones de base (solo en PROG)
                        Rectangle {
                            visible: root.calcProg

                            Layout.fillWidth: true
                            Layout.preferredHeight: baseCol.implicitHeight + 12

                            color: root.sidebarSurface
                            radius: root.radius

                            ColumnLayout {
                                id: baseCol

                                anchors {
                                    left: parent.left
                                    right: parent.right
                                    top: parent.top
                                    margins: 6
                                }

                                spacing: 2

                                Repeater {
                                    model: root.calcBaseRows(root.calcShownValue, root.calcBits)

                                    RowLayout {
                                        id: baseRow

                                        required property var modelData

                                        Layout.fillWidth: true
                                        spacing: 8

                                        Text {
                                            Layout.preferredWidth: 54

                                            text: baseRow.modelData.label
                                            color: root.accent

                                            font {
                                                family: root.fontFamily
                                                pixelSize: 10
                                                bold: true
                                            }
                                        }

                                        Text {
                                            Layout.fillWidth: true

                                            text: baseRow.modelData.text
                                            color: "white"
                                            elide: Text.ElideRight

                                            font {
                                                family: root.fontFamily
                                                pixelSize: 11
                                            }

                                            // click = copiar
                                            MouseArea {
                                                anchors.fill: parent
                                                onClicked: {
                                                    if (baseRow.modelData.copy !== "")
                                                        Quickshell.execDetached(["wl-copy", baseRow.modelData.copy])
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // teclado
                        GridLayout {
                            Layout.fillWidth: true

                            columns: 6
                            rowSpacing: 4
                            columnSpacing: 4

                            Repeater {
                                model: root.calcPadModel(root.calcProg)

                                Rectangle {
                                    id: padBtn

                                    required property var modelData

                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 40
                                    Layout.preferredHeight: 30
                                    Layout.columnSpan: modelData.span

                                    radius: root.radius

                                    color: {
                                        if (modelData.kind === "eq")
                                            return padArea.pressed ? root.accentText : root.accent

                                        if (modelData.kind === "num")
                                            return padArea.containsMouse ? root.sidebarSurfaceHi : root.sidebarSurface

                                        return padArea.containsMouse ? root.sidebarSurface : root.sidebarSurfaceHi
                                    }

                                    Text {
                                        anchors.centerIn: parent

                                        text: padBtn.modelData.label

                                        color: {
                                            if (padBtn.modelData.kind === "eq")
                                                return root.accentText

                                            if (padBtn.modelData.kind === "clear")
                                                return root.danger

                                            if (padBtn.modelData.kind === "fn" || padBtn.modelData.kind === "hex")
                                                return root.accent

                                            return "white"
                                        }

                                        font {
                                            family: root.fontFamily
                                            pixelSize: 12
                                        }
                                    }

                                    MouseArea {
                                        id: padArea

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: root.calcPress(padBtn.modelData)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
