import QtQuick

// Paleta Tayama (la misma de home.nix). Si cambias colores allá, cámbialos aquí.
QtObject {
    readonly property color bg: "#161614"
    readonly property color bgAlt: "#1e1e1b"
    readonly property color bgHi: "#2a2a26"
    readonly property color line: "#4a4943"
    readonly property color fgDim: "#8e8b80"
    readonly property color fg: "#e9e4d4"
    readonly property color fgHi: "#f5f1e4"
    readonly property color error: "#c9695c"

    readonly property string fontFamily: "Iosevka Nerd Font"

    // Debe coincidir con bar.default.thickness de Noctalia
    readonly property int barHeight: 28

    // Misma opacidad que las ventanas de Hyprland (active_opacity).
    // Solo los fondos son translúcidos: imágenes y texto se ven nítidos.
    readonly property real panelOpacity: 0.8
    readonly property color panelBg: Qt.rgba(0.0863, 0.0863, 0.0784, panelOpacity)
    readonly property color cardBg: Qt.rgba(0.1176, 0.1176, 0.1059, panelOpacity)
    readonly property color scrim: Qt.rgba(0.0863, 0.0863, 0.0784, 0.88)
}
