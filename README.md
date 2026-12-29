# Tayama — NixOS rice

Configuración de NixOS minimalista, plana y monocromática: tinta oscura con texto crema, **sin bordes redondeados** y animaciones rápidas. Todo es declarativo con flakes y Home Manager, y el escritorio funciona con un **shell propio escrito en Quickshell** (con Noctalia como alternativa).

<!-- Agrega aquí una captura: ![screenshot](screenshots/desktop.png) -->

## Qué incluye

| Componente | Herramienta |
|---|---|
| Sistema | NixOS 26.11 con flakes |
| Gestor de ventanas | Hyprland (configuración en Lua) |
| Shell (barra, lanzador, notificaciones, fondos, barras laterales) | Quickshell, shell propio `askepios` |
| Shell alternativo | [Noctalia](https://docs.noctalia.dev) v5 (se activa con un interruptor) |
| Dotfiles | Home Manager |
| Terminal | kitty |
| Editor | Doom Emacs con tema propio `tayama` |
| Fuente | Iosevka Nerd Font |
| Cursor | Phinger Cursors (oscuro) |
| GTK / Qt | Adwaita oscuro, sin esquinas redondeadas |
| Música | Spotify + spotatui |
| Chat | Vesktop |

## El shell `askepios`

Un solo archivo de Quickshell (`quickshell/askepios/shell.qml`) que incluye:

- **Barra superior:** escritorios, reproductor con visualizador, clima, reloj, bandeja del sistema, batería y volumen.
- **Lanzador de aplicaciones** y **menú de apagado**.
- **Notificaciones** con avisos flotantes e historial.
- **Fondos de pantalla:** los dibuja el propio shell y tiene selector.
- **Barra derecha:** visor de Danbooru, reproductor, calendario, recursos del sistema e historial de notificaciones.
- **Barra izquierda:** explorador de Danbooru y calculadora.

> Los visores de Danbooru pueden mostrar contenido para adultos, según las etiquetas que busques.

### Cambiar de shell

En `home.nix`, al inicio:

```nix
shellChoice = "askepios"; # "noctalia" | "askepios"
```

Cambia la palabra, haz `rebuild` y reinicia sesión. Cada opción trae sus propios atajos.

## Estructura

```
.
├── flake.nix
├── flake.lock
├── configuration.nix          # sistema: paquetes, fuentes, servicios
├── hardware-configuration.nix # específico de cada máquina
├── home.nix                   # usuario: Hyprland, kitty, GTK, paleta, atajos
├── emacs/
│   └── tayama-theme.el        # tema de Emacs para Doom
└── quickshell/
    ├── askepios/shell.qml     # el shell propio
    └── sidebar/               # paneles laterales que se usan con Noctalia
```

## Instalación

> Esta config es para **mi** laptop. Cambia lo que se indica abajo antes de usarla.

1. Clona el repositorio:
   ```
   git clone https://github.com/Askepios-Dev/NixOS-Askepios ~/nixos
   cd ~/nixos
   ```
2. **Regenera el hardware** de tu máquina (no uses el mío):
   ```
   sudo nixos-generate-config --show-hardware-config > hardware-configuration.nix
   ```
3. Edita lo personal (ver abajo).
4. Aplica:
   ```
   git add .
   sudo nixos-rebuild switch --flake ~/nixos#nixos
   ```
5. Cierra sesión y vuelve a entrar.

> **Los flakes solo ven archivos que git conoce.** Si agregas un archivo nuevo, haz `git add` antes del rebuild o fallará con "not tracked by Git".

## Lo que debes cambiar

En `home.nix`:

- **Usuario:** `askepios` aparece en `home.username`, `home.homeDirectory` y en la ruta del wallpaper.
- **Monitor:** `monitor` (`eDP-1`, `1920x1080@144`). Revisa los tuyos con `hyprctl monitors`.
- **Teclado:** layout `us` con variante **Dvorak**. Cambia `kb_layout` y `kb_variant`.
- **Alias `rebuild`:** usa el host `nixos`.
- **Inicio automático:** el bloque `hyprland.start` abre mis apps (navegador, Spotify, htop, Vesktop).
- **SSH:** el bloque `programs.ssh` usa mi clave para GitHub.

En `quickshell/askepios/shell.qml`:

- **Clima:** las coordenadas de la URL de `wttr.in` son de mi ciudad. Cambia las tuyas.
- **Fondos:** el selector lee `~/Pictures/Wallpapers`.

## Atajos de teclado

| Atajo | Acción |
|---|---|
| `SUPER + Enter` | Abrir kitty |
| `SUPER` (solo) | Lanzador de aplicaciones |
| `SUPER + Esc` | Menú de apagado |
| `SUPER + R` | Barra derecha |
| `SUPER + L` | Barra izquierda |
| `SUPER + N` | Notificaciones |
| `SUPER + W` | Selector de fondos |
| `Print` o `SUPER + SHIFT + S` | Captura de una zona |
| `SUPER + Print` | Captura de pantalla completa |
| `SUPER + Q` | Cerrar ventana |
| `SUPER + F` | Pantalla completa |
| `SUPER + Space` | Alternar ventana flotante |
| `SUPER + 1…9, 0` | Ir al escritorio 1…10 |
| `SUPER + SHIFT + 1…9, 0` | Mover la ventana a ese escritorio |
| `SUPER + CTRL + flechas` | Mover ventana |
| `SUPER + SHIFT + flechas` | Redimensionar ventana |
| `F2` / `F3` | Bajar / subir volumen |
| `F5` / `F6` | Bajar / subir brillo |

Las capturas se guardan en `~/Pictures/Screenshots` y se copian al portapapeles.

## Editar el shell

El archivo instalado por Nix es de solo lectura, así que para probar cambios en vivo, sin `rebuild`:

```
pkill -f "qs -c askepios"
qs -p ~/nixos/quickshell/askepios
```

Quickshell recarga cada vez que guardas, y los errores salen en esa terminal. Cuando algo te guste: `git add .`, `rebuild` y reinicia sesión.

Los colores están al inicio de `shell.qml` (bloque `TEMA`). Ojo: en QML un color con transparencia se escribe `#AARRGGBB`, con la opacidad primero.

## Doom Emacs

Doom **no** se instala desde Nix:

```
git clone --depth 1 https://github.com/doomemacs/doomemacs ~/.config/emacs
~/.config/emacs/bin/doom install
```

El tema `tayama` se copia solo a `~/.config/doom/themes/`. Actívalo en `~/.config/doom/config.el`:

```elisp
(setq doom-theme 'tayama)
(setq doom-font (font-spec :family "Iosevka Nerd Font Mono" :size 16))
```

## Notas

- **Discord:** el paquete `discord` de nixpkgs dio errores (`Cannot find module 'discord_desktop_core'`), por eso uso Vesktop.
- **Cursor:** se fija con `home.pointerCursor` y las variables `XCURSOR_*`. Hay que cerrar sesión y volver a entrar para que cambie.
- **Rollback:** si algo se rompe, `sudo nixos-rebuild switch --rollback` vuelve a la generación anterior.
- **Sin bloqueo automático:** el shell propio no trae pantalla de bloqueo ni gestión de inactividad. Noctalia sí los trae.

## Créditos

- Inspiración visual: [ArchEclipse](https://github.com/AymanLyesri/ArchEclipse) y un rice monocromático visto en r/unixporn.
- [Quickshell](https://quickshell.org), [Hyprland](https://hypr.land), [Home Manager](https://github.com/nix-community/home-manager), [Doom Emacs](https://github.com/doomemacs/doomemacs), [Noctalia](https://github.com/noctalia-dev/noctalia) y [Phinger Cursors](https://github.com/phisch/phinger-cursors).
