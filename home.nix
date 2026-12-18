{ pkgs, inputs, lib, ... }:

{
  home.username = "askepios";
  home.homeDirectory = "/home/askepios";
  home.stateVersion = "26.11";
  home.packages = with pkgs; [
     bibata-cursors
     spotatui
  ];

  # Cursor global para GTK / X11 / Wayland
    home.pointerCursor = {
       enable = true;
       name = "Bibata-Modern-Ice";
       package = pkgs.bibata-cursors;
       size = 24;
       gtk.enable = true;
       x11.enable = true;
    };

    home.sessionVariables = {
       HYPRCURSOR_THEME = "Bibata-Modern-Ice";
       HYPRCURSOR_SIZE = "18";
    };

  imports = [ inputs.noctalia.homeModules.default ];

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
        { _args = [ "XCURSOR_SIZE" "24" ]; }
        { _args = [ "HYPRCURSOR_SIZE" "24" ]; }
        { _args = [ "HYPRCURSOR_THEME" "Bibata-Modern-Ice" ]; }
      ];

      # --- Keybinds ---
      bind = [
        { _args = [ "SUPER + RETURN" (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("kitty")'') ]; }
        { _args = [ "SUPER + Q" (lib.generators.mkLuaInline "hl.dsp.window.close()") ]; }
        { _args = [ "SUPER + M" (lib.generators.mkLuaInline "hl.dsp.exit()") ]; }
        { _args = [ "SUPER + E" (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("noctalia")'') ]; }
        { _args = [ "SUPER + F" (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("firefox")'') ]; }

        # --- Workspaces ---
        { _args = [ "SUPER + 1" (lib.generators.mkLuaInline ''hl.dsp.focus({ workspace = "1" })'') ]; }
        { _args = [ "SUPER + 2" (lib.generators.mkLuaInline ''hl.dsp.focus({ workspace = "2" })'') ]; }
        { _args = [ "SUPER + 3" (lib.generators.mkLuaInline ''hl.dsp.focus({ workspace = "3" })'') ]; }
        { _args = [ "SUPER + 4" (lib.generators.mkLuaInline ''hl.dsp.focus({ workspace = "4" })'') ]; }
        { _args = [ "SUPER + 5" (lib.generators.mkLuaInline ''hl.dsp.focus({ workspace = "5" })'') ]; }

        # --- Launcher de Noctalia con solo SUPER ---
        { _args = [ "Super_L" (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("noctalia msg panel-toggle launcher")'') (lib.generators.mkLuaInline "{ release = true }") ]; }
        { _args = [ "SUPER + ESCAPE" (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("noctalia msg panel-toggle session")'') ]; }

        # --- Mover ventanas ---
        { _args = [ "SUPER + SHIFT + 1" (lib.generators.mkLuaInline ''hl.dsp.window.move({ workspace = "1" })'') ]; }
        { _args = [ "SUPER + SHIFT + 2" (lib.generators.mkLuaInline ''hl.dsp.window.move({ workspace = "2" })'') ]; }
        { _args = [ "SUPER + SHIFT + 3" (lib.generators.mkLuaInline ''hl.dsp.window.move({ workspace = "3" })'') ]; }
        { _args = [ "SUPER + SHIFT + 4" (lib.generators.mkLuaInline ''hl.dsp.window.move({ workspace = "4" })'') ]; }
        { _args = [ "SUPER + SHIFT + 5" (lib.generators.mkLuaInline ''hl.dsp.window.move({ workspace = "5" })'') ]; }

        # --- Mover ventana con SUPER + CTRL + flechas ---
        { _args = [ "SUPER + CTRL + left"  (lib.generators.mkLuaInline ''hl.dsp.window.move({ direction = "l" })'') ]; }
        { _args = [ "SUPER + CTRL + right" (lib.generators.mkLuaInline ''hl.dsp.window.move({ direction = "r" })'') ]; }
        { _args = [ "SUPER + CTRL + up"    (lib.generators.mkLuaInline ''hl.dsp.window.move({ direction = "u" })'') ]; }
        { _args = [ "SUPER + CTRL + down"  (lib.generators.mkLuaInline ''hl.dsp.window.move({ direction = "d" })'') ]; }

        # --- Redimensionar ventana con SUPER + SHIFT + flechas ---
        { _args = [ "SUPER + SHIFT + left"  (lib.generators.mkLuaInline ''hl.dsp.window.resize({ x = -50, y = 0, relative = true })'') ]; }
        { _args = [ "SUPER + SHIFT + right" (lib.generators.mkLuaInline ''hl.dsp.window.resize({ x = 50, y = 0, relative = true })'') ]; }
        { _args = [ "SUPER + SHIFT + up"    (lib.generators.mkLuaInline ''hl.dsp.window.resize({ x = 0, y = -50, relative = true })'') ]; }
        { _args = [ "SUPER + SHIFT + down"  (lib.generators.mkLuaInline ''hl.dsp.window.resize({ x = 0, y = 50, relative = true })'') ]; }

        # --- Mover ventana arrastrando con SUPER + clic izquierdo ---
        { _args = [ "SUPER + mouse:272" (lib.generators.mkLuaInline "hl.dsp.window.drag()") (lib.generators.mkLuaInline "{ mouse = true }") ]; }

        # --- Redimensionar ventana arrastrando con SUPER + clic derecho ---
        { _args = [ "SUPER + mouse:273" (lib.generators.mkLuaInline "hl.dsp.window.resize()") (lib.generators.mkLuaInline "{ mouse = true }") ]; }

        # --- Capturas ---
        { _args = [ "Print" (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("noctalia msg screenshot-region")'') ]; }
        { _args = [ "SUPER + Print" (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("noctalia msg screenshot-fullscreen")'') ]; }

        # --- Volumen ---
        { _args = [ "F2" (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")'') (lib.generators.mkLuaInline "{ repeating = true }") ]; }
        { _args = [ "F3" (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+")'') (lib.generators.mkLuaInline "{ repeating = true }") ]; }

        # --- NUEVO: Alternar ventana flotante con SUPER + Space ---
        { _args = [ "SUPER + SPACE" (lib.generators.mkLuaInline "hl.dsp.window.float()") ]; }
      ];

      # --- Ejecutar Noctalia al iniciar ---
      on = {
        _args = [
          "hyprland.start"
          (lib.generators.mkLuaInline ''
             function()
                hl.exec_cmd("noctalia")
                hl.exec_cmd("helium", { workspace = "2 silent" })
                hl.exec_cmd("spotify", { workspace = "4 silent" })
                hl.exec_cmd("rym", { workspace = "4 silent" })
                hl.exec_cmd("htop", { workspace = "5 silent" })
             end
            '')
        ];
      };

      # --- Teclado Dvorak y transparencia/blur global ---
      config = {
        input = {
          kb_layout = "us";
          kb_variant = "dvorak";
        };

        general = {
           gaps_in = 2;
           gaps_out = 4;
        };

        # Transparencia y desenfoque de ventanas
        decoration = {
          rounding = 0;
          active_opacity = 0.90;
          inactive_opacity = 0.80;

          blur = {
            enabled = true;
            size = 5;
            passes = 3;
            new_optimizations = true;
          };

          shadow = {
            enabled = true;
            range = 4;
            render_power = 3;
            color = "rgba(1a1a1aee)";
          };
        };
      };

      # --- Escritorios persistentes ---
      workspace_rule = [
        { workspace = "1"; monitor = "eDP-1"; persistent = true; default_name = "web"; }
        { workspace = "2"; monitor = "eDP-1"; persistent = true; default_name = "code"; }
        { workspace = "3"; monitor = "eDP-1"; persistent = true; default_name = "chat"; }
        { workspace = "4"; monitor = "eDP-1"; persistent = true; default_name = "game"; }
        { workspace = "5"; monitor = "eDP-1"; persistent = true; default_name = "design"; }
      ];
    };
  };

  home.shellAliases = {
     rebuild = "sudo nixos-rebuild switch --flake ~/nixos#nixos";
     clean = "sudo nix-collect-garbage -d";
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
        padding = { right = 1; };
      };
      display = {
        separator = "  ";
        color = "blue";
      };
      modules = [
        "title"
        "os"
        "kernel"
        "uptime"
        "packages"
        "memory"
        "disk"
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
      name = "Iosevka Nerd Font Mono";
      size = 12;
    };

    themeFile = "Catppuccin-Mocha";

    settings = {
      background_opacity = "0.85";
      background_blur = 5;
      dynamic_background_opacity = true;
      enable_audio_bell = false;
      remember_window_size = "no";
    };
  };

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
    enable = true;
    settings = {
      theme = {
        mode = "dark";
        source = "builtin";
        builtin = "Catppuccin";
      };

      bar.default = {
        position = "top";

        # Reduce el ancho horizontal de la barra
        margin_ends = 200;

        start = [ "workspaces" ];
        center = [ "clock" "audio_visualizer" ];
        end = [ "media" "controlCenter" "network" "volume" "battery" ];
      };

      widget.network = {
        show_label = false;
      };
    };
  };
}
