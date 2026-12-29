{
  pkgs,
  inputs,
  lib,
  ...
}:

let
  # ┌──────────────────────────────────────────────────────────┐
  # │  PALETA "TAYAMA" — monocromática oscura, tinta + crema   │
  # │  Todo el sistema (Noctalia, kitty, emacs, GTK, Hyprland) │
  # │  sale de estos mismos colores.                           │
  # └──────────────────────────────────────────────────────────┘
  c = {
    bg = "#161614"; # fondo principal (tinta tibia)
    bgAlt = "#1e1e1b"; # superficies secundarias
    bgHi = "#2a2a26"; # hover / selección
    line = "#4a4943"; # bordes y separadores
    fgDim = "#8e8b80"; # texto secundario
    fg = "#e9e4d4"; # texto principal (crema)
    fgHi = "#f5f1e4"; # texto resaltado
    error = "#c9695c";

    # ANSI apagados para que el terminal siga la estética B/N
    black = "#161614";
    red = "#b5655a";
    green = "#8c9a76";
    yellow = "#c4b184";
    blue = "#7f929e";
    magenta = "#9c8797";
    cyan = "#7f9c98";
    white = "#cfcabb";
    bBlack = "#4a4943";
    bRed = "#cf7c70";
    bGreen = "#a3b28b";
    bYellow = "#d9c698";
    bBlue = "#97abb8";
    bMagenta = "#b5a0b0";
    bCyan = "#98b5b0";
    bWhite = "#f5f1e4";
  };

  noHash = s: lib.removePrefix "#" s;
  wsNames = [
    "web"
    "code"
    "chat"
    "game"
    "design"
    "6"
    "7"
    "8"
    "9"
    "10"
  ];

  workspaceBinds = lib.concatLists (
    lib.genList (
      i:
      let
        ws = toString (i + 1);
        key = toString (lib.mod (i + 1) 10);
      in
      [
        {
          _args = [
            "SUPER + ${key}"
            (lib.generators.mkLuaInline ''hl.dsp.focus({ workspace = "${ws}" })'')
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + ${key}"
            (lib.generators.mkLuaInline ''hl.dsp.window.move({ workspace = "${ws}" })'')
          ];
        }
      ]
    ) 10
  );

  # ┌──────────────────────────────────────────────────────────┐
  # │  SHELL DEL ESCRITORIO: "noctalia" o "askepios"           │
  # │  Cambia esta palabra y haz rebuild para alternar.        │
  # └──────────────────────────────────────────────────────────┘
  shellChoice = "askepios";

  qsIpc =
    target:
    lib.generators.mkLuaInline ''hl.dsp.exec_cmd("qs -c askepios ipc call ${target} toggle")'';

  screenshotRegion = pkgs.writeShellScript "screenshot-region" ''
    mkdir -p "$HOME/Pictures/Screenshots"
    f="$HOME/Pictures/Screenshots/$(date +%F_%H-%M-%S).png"
    g="$(${pkgs.slurp}/bin/slurp)" || exit 0
    ${pkgs.grim}/bin/grim -g "$g" "$f" \
      && ${pkgs.wl-clipboard}/bin/wl-copy < "$f" \
      && ${pkgs.libnotify}/bin/notify-send -i "$f" "Screenshot" "Saved and copied to clipboard"
  '';

  screenshotFull = pkgs.writeShellScript "screenshot-full" ''
    mkdir -p "$HOME/Pictures/Screenshots"
    f="$HOME/Pictures/Screenshots/$(date +%F_%H-%M-%S).png"
    ${pkgs.grim}/bin/grim "$f" \
      && ${pkgs.wl-clipboard}/bin/wl-copy < "$f" \
      && ${pkgs.libnotify}/bin/notify-send -i "$f" "Screenshot" "Saved and copied to clipboard"
  '';

  # Atajos cuando el shell es Noctalia (los de antes, sin cambios)
  noctaliaBinds = [
        {
          _args = [
            "SUPER + E"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("noctalia")'')
          ];
        }
        {
          _args = [
            "Super_L"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("noctalia msg panel-toggle launcher")'')
            (lib.generators.mkLuaInline "{ release = true }")
          ];
        }
        {
          _args = [
            "SUPER + ESCAPE"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("noctalia msg panel-toggle session")'')
          ];
        }
        {
          _args = [
            "SUPER + L"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("qs -c sidebar ipc call booru toggle")'')
          ];
        }
        {
          _args = [
            "Print"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("noctalia msg screenshot-region")'')
          ];
        }
        {
          _args = [
            "SUPER + Print"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("noctalia msg screenshot-fullscreen")'')
          ];
        }
        {
          _args = [
            "SUPER + R"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("qs -c sidebar ipc call sidebar toggle")'')
          ];
        }
  ];

  # Atajos cuando el shell es el tuyo (askepios)
  askepiosBinds = [
    {
      _args = [
        "Super_L"
        (qsIpc "launcher")
        (lib.generators.mkLuaInline "{ release = true }")
      ];
    }
    {
      _args = [
        "SUPER + ESCAPE"
        (qsIpc "power")
      ];
    }
    {
      _args = [
        "SUPER + R"
        (qsIpc "sidebar")
      ];
    }
    {
      _args = [
        "SUPER + L"
        (qsIpc "leftbar")
      ];
    }
    {
      _args = [
        "SUPER + N"
        (qsIpc "notifications")
      ];
    }
    {
      _args = [
        "SUPER + W"
        (qsIpc "wallpapers")
      ];
    }
    {
      _args = [
        "Print"
        (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("${screenshotRegion}")'')
      ];
    }
    {
      _args = [
        "SUPER + SHIFT + S"
        (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("${screenshotRegion}")'')
      ];
    }
    {
      _args = [
        "SUPER + Print"
        (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("${screenshotFull}")'')
      ];
    }
  ];

  shellBinds = if shellChoice == "noctalia" then noctaliaBinds else askepiosBinds;

  startShell =
    if shellChoice == "noctalia" then
      ''hl.exec_cmd("noctalia") hl.exec_cmd("qs -c sidebar")''
    else
      ''hl.exec_cmd("qs -c askepios")'';

  wallpaper = "/home/askepios/Pictures/Wallpapers/tayama.jpg";
  uiFont = "Iosevka Nerd Font";
  monoFont = "Iosevka Nerd Font Mono";
in
{
  home.username = "askepios";
  home.homeDirectory = "/home/askepios";
  home.stateVersion = "26.11";
  home.packages = with pkgs; [
    phinger-cursors
    vesktop
    obs-studio
    quickshell
    curl
    xdg-utils
    epic-games-launcher
    wl-clipboard
    grim
    slurp
    libnotify
    (spotatui.overrideAttrs (oldAttrs: {
      buildFeatures = (oldAttrs.buildFeatures or [ ]) ++ [ "local-files" ];
    }))
  ];

  xdg.configFile."doom/themes/tayama-theme.el".source = ./emacs/tayama-theme.el;
  xdg.configFile."quickshell/sidebar".source = ./quickshell/sidebar;
  xdg.configFile."quickshell/askepios".source = ./quickshell/askepios;

  # ── Archivos que viajan con el flake ──────────────────────────
  # home.file.".local/share/wallpapers/tayama.jpg".source = ./wallpapers/tayama.jpg;

  # Paleta personalizada para Noctalia
  xdg.configFile."noctalia/palettes/Tayama.json".text = builtins.toJSON {
    dark = {
      mPrimary = c.fg;
      mOnPrimary = c.bg;
      mSecondary = c.white;
      mOnSecondary = c.bg;
      mTertiary = c.fgDim;
      mOnTertiary = c.bg;
      mError = c.error;
      mOnError = c.bg;
      mSurface = c.bg;
      mOnSurface = c.fg;
      mSurfaceVariant = c.bgAlt;
      mOnSurfaceVariant = c.fgDim;
      mOutline = c.line;
      mShadow = "#000000";
      mHover = c.bgHi;
      mOnHover = c.fgHi;
      terminal = {
        background = c.bg;
        foreground = c.fg;
        cursor = c.fg;
        cursorText = c.bg;
        selectionBg = c.fg;
        selectionFg = c.bg;
        normal = {
          inherit (c)
            black
            red
            green
            yellow
            blue
            magenta
            cyan
            white
            ;
        };
        bright = {
          black = c.bBlack;
          red = c.bRed;
          green = c.bGreen;
          yellow = c.bYellow;
          blue = c.bBlue;
          magenta = c.bMagenta;
          cyan = c.bCyan;
          white = c.bWhite;
        };
      };
    };
  };

  # Cursor global para GTK / X11 / Wayland
  home.pointerCursor = {
    enable = true;
    name = "phinger-cursors-dark";
    package = pkgs.phinger-cursors;
    size = 24;
    gtk.enable = true;
    x11.enable = true;
  };

  imports = [ inputs.noctalia.homeModules.default ];

  home.sessionVariables = {
    RUST_SRC_PATH = "${pkgs.rustPlatform.rustLibSrc}";
  };

  # ┌──────────────────────────────────────────────────────────┐
  # │  CONFIGURACIÓN DE HYPRLAND                               │
  # └──────────────────────────────────────────────────────────┘
  wayland.windowManager.hyprland = {
    enable = true;
    package = null;
    portalPackage = null;
    configType = "lua";

    settings = {
      # --- Monitor ---
      monitor = {
        output = "eDP-1";
        mode = "1920x1080@144";
        position = "0x0";
        scale = "1";
      };

      # --- Variables de entorno ---
      env = [
        {
          _args = [
            "XCURSOR_SIZE"
            "24"
          ];
        }
        {
          _args = [
            "HYPRCURSOR_SIZE"
            "24"
          ];
        }
        {
          _args = [
            "HYPRCURSOR_THEME"
            "phinger-cursors-dark"
          ];
        }
      ];

      # --- Animations fast ---
      animation = [
        {
          leaf = "global";
          enabled = true;
          speed = 2.5;
          bezier = "default";
        }
        {
          leaf = "windows";
          enabled = true;
          speed = 2.5;
          bezier = "default";
        }
        {
          leaf = "layers";
          enabled = true;
          speed = 2;
          bezier = "default";
        }
        {
          leaf = "fade";
          enabled = true;
          speed = 2;
          bezier = "default";
        }
        {
          leaf = "border";
          enabled = true;
          speed = 2;
          bezier = "default";
        }
        {
          leaf = "workspaces";
          enabled = true;
          speed = 2.5;
          bezier = "default";
        }
      ];

      # --- Keybinds ---
      bind = [
        # Foco con flechas
        {
          _args = [
            "SUPER + left"
            (lib.generators.mkLuaInline ''hl.dsp.focus({ direction = "left" })'')
          ];
        }
        {
          _args = [
            "SUPER + right"
            (lib.generators.mkLuaInline ''hl.dsp.focus({ direction = "right" })'')
          ];
        }
        {
          _args = [
            "SUPER + up"
            (lib.generators.mkLuaInline ''hl.dsp.focus({ direction = "up" })'')
          ];
        }
        {
          _args = [
            "SUPER + down"
            (lib.generators.mkLuaInline ''hl.dsp.focus({ direction = "down" })'')
          ];
        }

        # Ventanas
        {
          _args = [
            "SUPER + SHIFT + Q"
            (lib.generators.mkLuaInline "hl.dsp.window.kill()")
          ];
        }
        {
          _args = [
            "SUPER + CTRL + SPACE"
            (lib.generators.mkLuaInline "hl.dsp.window.pin()")
          ];
        }
        {
          _args = [
            "SUPER + CTRL + Return"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("[float] kitty")'')
          ];
        }

        # Escritorios
        {
          _args = [
            "SUPER + TAB"
            (lib.generators.mkLuaInline ''hl.dsp.focus({ workspace = "prev" })'')
          ];
        }
        {
          _args = [
            "SUPER + mouse_down"
            (lib.generators.mkLuaInline ''hl.dsp.focus({ workspace = "e+1" })'')
          ];
        }
        {
          _args = [
            "SUPER + mouse_up"
            (lib.generators.mkLuaInline ''hl.dsp.focus({ workspace = "e-1" })'')
          ];
        }
        {
          _args = [
            "SUPER + S"
            (lib.generators.mkLuaInline "hl.dsp.workspace.toggle_special()")
          ];
        }
        {
          _args = [
            "SUPER + CTRL + S"
            (lib.generators.mkLuaInline ''hl.dsp.window.move({ workspace = "special" })'')
          ];
        }

        # Teclas Fn
        {
          _args = [
            "XF86AudioRaiseVolume"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+")'')
            (lib.generators.mkLuaInline "{ locked = true, repeating = true }")
          ];
        }
        {
          _args = [
            "XF86AudioLowerVolume"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")'')
            (lib.generators.mkLuaInline "{ locked = true, repeating = true }")
          ];
        }
        {
          _args = [
            "XF86AudioMute"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")'')
            (lib.generators.mkLuaInline "{ locked = true }")
          ];
        }
        {
          _args = [
            "XF86MonBrightnessUp"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("brightnessctl set 5%+")'')
            (lib.generators.mkLuaInline "{ locked = true, repeating = true }")
          ];
        }
        {
          _args = [
            "XF86MonBrightnessDown"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("brightnessctl --min-value=1 set 5%-")'')
            (lib.generators.mkLuaInline "{ locked = true, repeating = true }")
          ];
        }
        {
          _args = [
            "SUPER + E"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("emacs")'')
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + E"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("luciole")'')
          ];
        }
        {
          _args = [
            "SUPER + RETURN"
            (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("kitty")'')
          ];
        }
        {
          _args = [
            "SUPER + Q"
            (lib.generators.mkLuaInline "hl.dsp.window.close()")
          ];
        }
        {
          _args = [
            "SUPER + M"
            (lib.generators.mkLuaInline "hl.dsp.exit()")
          ];
        }

        # --- Launcher de Noctalia con solo SUPER ---

        # --- Mover ventanas ---
        {
          _args = [
            "SUPER + SHIFT + 1"
            (lib.generators.mkLuaInline ''hl.dsp.window.move({ workspace = "1" })'')
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + 2"
            (lib.generators.mkLuaInline ''hl.dsp.window.move({ workspace = "2" })'')
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + 3"
            (lib.generators.mkLuaInline ''hl.dsp.window.move({ workspace = "3" })'')
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + 4"
            (lib.generators.mkLuaInline ''hl.dsp.window.move({ workspace = "4" })'')
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + 5"
            (lib.generators.mkLuaInline ''hl.dsp.window.move({ workspace = "5" })'')
          ];
        }

        # --- Mover ventana con SUPER + CTRL + flechas ---
        {
          _args = [
            "SUPER + CTRL + left"
            (lib.generators.mkLuaInline ''hl.dsp.window.move({ direction = "l" })'')
          ];
        }
        {
          _args = [
            "SUPER + CTRL + right"
            (lib.generators.mkLuaInline ''hl.dsp.window.move({ direction = "r" })'')
          ];
        }
        {
          _args = [
            "SUPER + CTRL + up"
            (lib.generators.mkLuaInline ''hl.dsp.window.move({ direction = "u" })'')
          ];
        }
        {
          _args = [
            "SUPER + CTRL + down"
            (lib.generators.mkLuaInline ''hl.dsp.window.move({ direction = "d" })'')
          ];
        }

        # --- Redimensionar ventana con SUPER + SHIFT + flechas ---
        {
          _args = [
            "SUPER + F"
            (lib.generators.mkLuaInline ''hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" })'')
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + left"
            (lib.generators.mkLuaInline "hl.dsp.window.resize({ x = -50, y = 0, relative = true })")
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + right"
            (lib.generators.mkLuaInline "hl.dsp.window.resize({ x = 50, y = 0, relative = true })")
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + up"
            (lib.generators.mkLuaInline "hl.dsp.window.resize({ x = 0, y = -50, relative = true })")
          ];
        }
        {
          _args = [
            "SUPER + SHIFT + down"
            (lib.generators.mkLuaInline "hl.dsp.window.resize({ x = 0, y = 50, relative = true })")
          ];
        }

        # --- Mover ventana arrastrando con SUPER + clic izquierdo ---
        {
          _args = [
            "SUPER + mouse:272"
            (lib.generators.mkLuaInline "hl.dsp.window.drag()")
            (lib.generators.mkLuaInline "{ mouse = true }")
          ];
        }

        # --- Redimensionar ventana arrastrando con SUPER + clic derecho ---
        {
          _args = [
            "SUPER + mouse:273"
            (lib.generators.mkLuaInline "hl.dsp.window.resize()")
            (lib.generators.mkLuaInline "{ mouse = true }")
          ];
        }


        # --- Capturas ---

        # --- Barra lateral

        # --- NUEVO: Alternar ventana flotante con SUPER + Space ---
        {
          _args = [
            "SUPER + SPACE"
            (lib.generators.mkLuaInline "hl.dsp.window.float()")
          ];
        }
      ]
      ++ workspaceBinds
      ++ shellBinds;

      # --- Ejecutar Noctalia al iniciar ---
      on = {
        _args = [
          "hyprland.start"
          (lib.generators.mkLuaInline ''
            function()
               ${startShell}
               hl.exec_cmd("helium", { workspace = "2 silent" })
               hl.exec_cmd("spotify", { workspace = "4 silent" })
               hl.exec_cmd("kitty -e htop", { workspace = "5 silent" })
               hl.exec_cmd("vesktop", { workspace = "6 silent" })
            end
          '')
        ];
      };

      # --- Teclado Dvorak + estilo plano, sin redondeo ni transparencia ---
      config = {
        binds = {
          workspace_back_and_forth = true;
          allow_workspace_cycles = true;
        };
        input = {
          kb_layout = "us";
          kb_variant = "dvorak";
          touchpad = {
            natural_scroll = true;
          };
        };

        # Ventanas pegadas entre sí y contra la barra, solo una línea fina de borde
        general = {
          gaps_in = 1;
          gaps_out = 1;
          border_size = 1;
          col = {
            active_border = "rgba(${noHash c.fg}ff)";
            inactive_border = "rgba(${noHash c.line}ff)";
          };
        };

        decoration = {
          rounding = 0;
          active_opacity = 0.8;
          inactive_opacity = 0.8;
          blur.enabled = true;
          shadow.enabled = false;
        };

        # Sin logo ni fondo por defecto de Hyprland (el wallpaper lo pone Noctalia)
        misc = {
          force_default_wallpaper = 0;
          disable_hyprland_logo = true;
          background_color = "rgb(${noHash c.bg})";
        };
      };

      # --- Escritorios persistentes ---
      workspace_rule = lib.imap1 (i: name: {
        workspace = toString i;
        monitor = "eDP-1";
        persistent = true;
        default_name = name;
      }) wsNames;
    };
  };

  home.shellAliases = {
    rebuild = "sudo nixos-rebuild switch --flake ~/nixos#nixos";
    clean = "sudo nix-collect-garbage -d";
    update = "nix flake update --flake ~/nixos && sudo nixos-rebuild switch --flake ~/nixos#nixos";
  };

  # ┌──────────────────────────────────────────────────────────┐
  # │  CONFIGURACIÓN DE FastFetch                              │
  # └──────────────────────────────────────────────────────────┘
  programs.fastfetch = {
    enable = true;
    settings = {
      logo = {
        type = "builtin";
        source = "nixos_old_small";
        color = {
          "1" = "white";
          "2" = "white";
        };
        padding = {
          right = 1;
        };
      };
      display = {
        separator = "  ";
        color = "white";
      };
      modules = [
        "title"
        "os"
        "kernel"
        "uptime"
        "packages"
        "memory"
        "disk"
        {
          type = "disk";
          key = "OS Age";
          folders = "/";
          format = "{days} days (installed {create-time:10})";
        }
      ];
    };
  };

  # ┌──────────────────────────────────────────────────────────┐
  # │  CONFIGURACIÓN DE BASH                                   │
  # └──────────────────────────────────────────────────────────┘
  programs.bash = {
    enable = true;
    initExtra = ''
      if [ -z "$NO_FASTFETCH" ]; then
        fastfetch
      fi
    '';
  };

  # ┌──────────────────────────────────────────────────────────┐
  # │  CONFIGURACIÓN DE KITTY                                  │
  # └──────────────────────────────────────────────────────────┘
  programs.kitty = {
    enable = true;

    font = {
      name = monoFont;
      size = 12;
    };

    # Sin themeFile: los colores salen de la paleta Tayama
    settings = {
      background_opacity = "1.0";
      dynamic_background_opacity = false;
      enable_audio_bell = false;
      remember_window_size = "no";
      confirm_os_window_close = 0;

      # Plano y sin adornos
      hide_window_decorations = "yes";
      window_padding_width = 8;
      window_border_width = 0;
      cursor_shape = "block";
      cursor_blink_interval = 0;
      tab_bar_style = "separator";
      tab_separator = " │ ";
      tab_bar_edge = "top";

      # Colores
      foreground = c.fg;
      background = c.bg;
      selection_foreground = c.bg;
      selection_background = c.fg;
      cursor = c.fg;
      cursor_text_color = c.bg;
      url_color = c.fgHi;
      active_border_color = c.fg;
      inactive_border_color = c.line;
      active_tab_foreground = c.bg;
      active_tab_background = c.fg;
      inactive_tab_foreground = c.fgDim;
      inactive_tab_background = c.bgAlt;
      tab_bar_background = c.bg;

      color0 = c.black;
      color8 = c.bBlack;
      color1 = c.red;
      color9 = c.bRed;
      color2 = c.green;
      color10 = c.bGreen;
      color3 = c.yellow;
      color11 = c.bYellow;
      color4 = c.blue;
      color12 = c.bBlue;
      color5 = c.magenta;
      color13 = c.bMagenta;
      color6 = c.cyan;
      color14 = c.bCyan;
      color7 = c.white;
      color15 = c.bWhite;
    };
  };

  # ┌──────────────────────────────────────────────────────────┐
  # │  GTK / QT: oscuro, plano, sin esquinas redondeadas       │
  # └──────────────────────────────────────────────────────────┘
  gtk = {
    enable = true;
    theme = {
      name = "Adwaita-dark";
      package = pkgs.gnome-themes-extra;
    };
    font = {
      name = uiFont;
      size = 10;
    };

    # libadwaita (GTK4) ignora el tema por nombre, así que se recolorea con CSS
    gtk4.extraCss = ''
      @define-color accent_bg_color ${c.fg};
      @define-color accent_fg_color ${c.bg};
      @define-color accent_color ${c.fg};
      @define-color window_bg_color ${c.bg};
      @define-color window_fg_color ${c.fg};
      @define-color view_bg_color ${c.bg};
      @define-color view_fg_color ${c.fg};
      @define-color headerbar_bg_color ${c.bg};
      @define-color headerbar_fg_color ${c.fg};
      @define-color headerbar_border_color ${c.line};
      @define-color card_bg_color ${c.bgAlt};
      @define-color card_fg_color ${c.fg};
      @define-color popover_bg_color ${c.bgAlt};
      @define-color popover_fg_color ${c.fg};
      @define-color sidebar_bg_color ${c.bgAlt};
      @define-color sidebar_fg_color ${c.fg};
      @define-color dialog_bg_color ${c.bg};
      @define-color dialog_fg_color ${c.fg};

      * {
        border-radius: 0;
        box-shadow: none;
        text-shadow: none;
      }
      window, .background, headerbar { border-radius: 0; }
    '';

    gtk3.extraCss = ''
      @define-color theme_bg_color ${c.bg};
      @define-color theme_fg_color ${c.fg};
      @define-color theme_base_color ${c.bg};
      @define-color theme_text_color ${c.fg};
      @define-color theme_selected_bg_color ${c.fg};
      @define-color theme_selected_fg_color ${c.bg};
      @define-color borders ${c.line};

      * {
        border-radius: 0;
        box-shadow: none;
        text-shadow: none;
      }
    '';
  };

  qt = {
    enable = true;
    platformTheme.name = "gtk3";
    style.name = "adwaita-dark";
  };

  dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";

  programs.ssh = {
    enable = true;
    settings = {
      "github.com" = {
        User = "git";
        IdentityFile = "~/.ssh/id_ed25519";
        IdentitiesOnly = true;
      };
    };
  };

  # ┌──────────────────────────────────────────────────────────┐
  # │  CONFIGURACIÓN DE NOCTALIA                               │
  # └──────────────────────────────────────────────────────────┘
  programs.noctalia = {
    enable = shellChoice == "noctalia";
    settings = {
      theme = {
        mode = "dark";
        source = "custom";
        custom_palette = "Tayama";
      };

      # Wallpaper
      wallpaper = {
        enabled = true;
        fill_mode = "crop";
        fill_color = "surface";
        transition = [ "fade" ];
        default.path = wallpaper;
      };

      # Sin esquinas redondeadas en ninguna superficie del shell
      shell = {
        corner_radius_scale = 0.0;
        font_family = uiFont;
        popup_shadows = false;
        animation = {
          enabled = true;
          speed = 2.0;
        };
        panel = {
          transparency_mode = "solid";
          borders = true;
          border_color = "outline";
          border_width = 1.0;
          shadow = false;
        };
      };

      # Barra totalmente pegada al borde superior, de lado a lado, plana
      bar.default = {
        position = "top";
        thickness = 28;
        background_opacity = 1.0;
        compositor_blur = false;
        shadow = false;
        border_width = 0.0;

        radius = 0;
        radius_top_left = 0;
        radius_top_right = 0;
        radius_bottom_left = 0;
        radius_bottom_right = 0;
        concave_edge_corners = false;

        margin_ends = 0;
        margin_edge = 0;
        margin_opposite_edge = 0;
        padding = 10;
        widget_spacing = 10;

        font_family = uiFont;
        font_weight = 500;

        # Sin cápsulas/píldoras: texto plano sobre la barra
        capsule = false;

        start = [ "workspaces" ];
        center = [
          "clock"
          "audio_visualizer"
        ];
        end = [
          "media"
          "control-center"
          "network"
          "volume"
          "battery"
        ];
      };

      widget.network = {
        show_label = false;
      };

      widget.workspaces = {
        display = "id";
        capsule_radius = 0;
        focused_color = "primary";
        occupied_color = "surface_variant";
        empty_color = "surface";
      };
    };
  };
}
