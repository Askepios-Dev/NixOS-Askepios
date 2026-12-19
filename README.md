# Tayama — NixOS rice

Configuración de NixOS minimalista, plana y monocromática: tinta oscura con texto crema, **sin bordes redondeados**, barra pegada al borde superior y animaciones rápidas. Todo se define de forma declarativa con flakes y Home Manager.

<!-- Agrega aquí una captura: ![screenshot](screenshots/desktop.png) -->

## Qué incluye

| Componente | Herramienta |
|---|---|
| Sistema | NixOS 26.11 con flakes |
| Gestor de ventanas | Hyprland (configuración en Lua) |
| Shell / barra / launcher | [Noctalia](https://docs.noctalia.dev) v5 |
| Dotfiles | Home Manager |
| Terminal | kitty |
| Editor | Doom Emacs con tema propio `tayama` |
| Fuente | Iosevka Nerd Font |
| Cursor | Phinger Cursors (oscuro) |
| GTK / Qt | Adwaita oscuro, sin esquinas redondeadas |
| Música | Spotify + spotatui |
| Chat | Vesktop |

## Estética

- Paleta única que sale de un solo lugar (el bloque `let` de `home.nix`) y se reutiliza en Noctalia, kitty, GTK, Hyprland y Emacs.
- Barra de ancho completo, plana, sin cápsulas ni sombras, pegada arriba.
- Ventanas sin redondeo, borde de 1px y gaps mínimos.
- Animaciones rápidas, tanto en Hyprland como en Noctalia.

### Paleta

| Rol | Color |
|---|---|
| Fondo | `#161614` |
| Superficie | `#1e1e1b` |
| Hover | `#2a2a26` |
| Líneas / bordes | `#4a4943` |
| Texto secundario | `#8e8b80` |
| Texto | `#e9e4d4` |
| Texto resaltado | `#f5f1e4` |

Los colores ANSI de la terminal son versiones apagadas (rojo `#b5655a`, verde `#8c9a76`, amarillo `#c4b184`, azul `#7f929e`) para mantener el aire blanco y negro.

## Estructura

```
.
├── flake.nix                  # entradas y definición del sistema
├── flake.lock
├── configuration.nix          # configuración del sistema (paquetes, fuentes, servicios)
├── hardware-configuration.nix # específico de cada máquina
├── home.nix                   # usuario: Hyprland, Noctalia, kitty, GTK, paleta
└── emacs/
    └── tayama-theme.el        # tema de Emacs para Doom
```

## Instalación

> Esta config está hecha para **mi** laptop. Antes de usarla, cambia lo que se indica abajo.

1. Clona el repositorio:
   ```
   git clone https://github.com/Askepios-Dev/NixOS-Askepios ~/nixos
   cd ~/nixos
   ```
2. **Regenera el hardware** de tu máquina (no uses el mío):
   ```
   sudo nixos-generate-config --show-hardware-config > hardware-configuration.nix
   ```
3. Edita lo personal (ver la sección siguiente).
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
- **Wallpaper:** la variable `wallpaper` del bloque `let` apunta a `~/Pictures/Wallpapers/tayama.jpg`. Pon tu imagen en esa ruta o cambia la variable.
- **Monitor:** en `monitor`, `eDP-1`, `1920x1080@144` y la escala. Revisa los tuyos con `hyprctl monitors`.
- **Teclado:** el layout es `us` con variante **Dvorak**. Si usas otro, cambia `kb_layout` y `kb_variant`.
- **Alias `rebuild`:** usa el host `nixos`. Si tu host se llama distinto, ajusta `flake.nix` y el alias.
- **Inicio automático:** el bloque `on = { ... "hyprland.start" ... }` abre mis apps (navegador, Vesktop, Spotify, htop). Quita o cambia lo que no uses.
- **SSH:** el bloque `programs.ssh` usa mi clave `~/.ssh/id_ed25519` para GitHub.

En `configuration.nix`: usuario, zona horaria, locale y los paquetes que prefieras.

## Atajos de teclado

| Atajo | Acción |
|---|---|
| `SUPER + Enter` | Abrir kitty |
| `SUPER` (solo) | Launcher de Noctalia |
| `SUPER + Esc` | Menú de sesión |
| `SUPER + Q` | Cerrar ventana |
| `SUPER + Space` | Alternar ventana flotante |
| `SUPER + 1…9, 0` | Ir al escritorio 1…10 |
| `SUPER + SHIFT + 1…9, 0` | Mover la ventana a ese escritorio |
| `SUPER + CTRL + flechas` | Mover ventana |
| `SUPER + SHIFT + flechas` | Redimensionar ventana |
| `SUPER + clic izq / der` | Arrastrar / redimensionar con el mouse |
| `Print` / `SUPER + Print` | Captura de región / pantalla completa |
| `F2` / `F3` | Bajar / subir volumen |
| `F5` / `F6` | Bajar / subir brillo |

El trackpad usa scroll natural (invertido).

## Doom Emacs

Doom **no** se instala desde Nix: se instala aparte.

```
git clone --depth 1 https://github.com/doomemacs/doomemacs ~/.config/emacs
~/.config/emacs/bin/doom install
```

El tema `tayama` se copia solo a `~/.config/doom/themes/`. Para activarlo, agrega esto a `~/.config/doom/config.el`:

```elisp
(setq doom-theme 'tayama)
(setq doom-font (font-spec :family "Iosevka Nerd Font Mono" :size 16))
(setq display-line-numbers-type 'relative)
```

Doom necesita `git`, `ripgrep` y `fd`.

## Notas

- **Discord:** el paquete `discord` de nixpkgs dio errores (`Cannot find module 'discord_desktop_core'`), por eso uso Vesktop.
- **Sin cursor de Hyprland por defecto:** el cursor se fija con `home.pointerCursor` y las variables `XCURSOR_*` / `HYPRCURSOR_*`. Hay que cerrar sesión y volver a entrar para que cambie.
- **Noctalia:** la GUI de ajustes guarda en `~/.local/state/noctalia/`. Si algo no cambia al editar `home.nix`, revisa ahí.
- **Rollback:** si algo se rompe, `sudo nixos-rebuild switch --rollback` vuelve a la generación anterior.

## Créditos

- Wallpaper: ilustración del manga *Supermarket no Ura de Yani Suu Futari* (スーパーの裏でヤニ吸うふたり). Todos los derechos son de su autor.
- Inspiración visual: un rice monocromático visto en r/unixporn.
- [Noctalia](https://github.com/noctalia-dev/noctalia), [Hyprland](https://hypr.land), [Home Manager](https://github.com/nix-community/home-manager), [Doom Emacs](https://github.com/doomemacs/doomemacs) y [Phinger Cursors](https://github.com/phisch/phinger-cursors).
