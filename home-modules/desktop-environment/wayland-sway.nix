{ lib, pkgs, username, config, ... }:
let
  commonConfig = import ./tiling-window-manager-config.nix;

in {
  options = {
    sway.enable = lib.mkEnableOption ''
      Enables sway wm environment.
    '';
  };

  config = lib.mkIf config.sway.enable {
    # TODO: move it in startup or smth later, so you don't have problems with i3
    home.sessionVariables = {
      NIXOS_OZONE_WL = 1;
      QT_QPA_PLATFORM = "wayland";
    };

    wayland = {
      windowManager.sway = {
        enable = true;
        systemd.variables = ["--all"];
        config = {
          # https://github.com/AlynxZhou/showmethekey
          floating.criteria = [
            {
              title = "Floating Window - Show Me The Key";
            }
          ];
          input."*" = {
            # modules/keyboard/locales-keyboard-layouts.nix
            xkb_layout = "us,ru";
            xkb_options = "grp:caps_toggle";
            repeat_delay = "750";
            repeat_rate = "25";
          };
          startup = [
            # { command = ''${pkgs.swaybg}/bin/swaybg -c "${config.lib.stylix.colors.withHashtag.base00}"''; always = true; }
            # { command = "${pkgs.windowtolayer}/bin/windowtolayer alacritty -e weathr"; always = true; }
            { command = "wezterm"; always = true; }
            # { # swayidle is here. The reason is that if you use a systemd service it fails to start
            #   # and then you have to import enviroment into it to make it work, and this also doesn't
            #   # work like meh, this is easier.
            #   # command = "swayidle -w timeout 7 'swaylock-plugin' \
            #   #                        timeout 12 'swaymsg \"output * power off\"' \
            #   #                        resume 'swaymsg \"output * power on\"'";
            #   command = ''bash -lc "${pkgs.swayidle}/bin/swayidle -w \
            #                   timeout ''$((7*60)) 'swaylock-plugin' \
            #                   timeout ''$((12*60)) 'swaymsg \"output * power off\"' \
            #                   resume 'swaymsg \"output * power on\"'"
            #             '';
            #   always = true;
            # }
            { command = "systemctl --user import-environment SWAYSOCK WAYLAND_DISPLAY XDG_RUNTIME_DIR"; always = true; }
            { command = "systemctl --user restart xremap"; always = true; }
            { command = "systemctl --user restart weathr-bg"; always = true; }
          ];
        } // (commonConfig {pkgs = pkgs; config = config; lib = lib;});
      };
    };

    # Moved weathr bg to systemd service so it works as expected after suspend or hibernation
    # (owervise there will be just black screen bg)
    systemd.user.services.weathr-bg = {
      Unit = {
        Description = "weathr windowtolayer background";
        After = [ "sway-session.target" ];
        PartOf = [ "sway-session.target" ];
      };
      Service = {
        ExecStart = "${pkgs.windowtolayer}/bin/windowtolayer ${pkgs.alacritty}/bin/alacritty -e ${pkgs.weathr}/bin/weathr";
        Restart = "on-failure";
        RestartSec = 1;
      };
      Install.WantedBy = [ "sway-session.target" ];
    };

    systemd.user.services.weathr-resume-watcher = {
      Unit = {
        Description = "Restart weathr-bg after suspend or hibernate";
        After = [ "sway-session.target" ];
        PartOf = [ "sway-session.target" ];
      };
      Service = {
        ExecStart = pkgs.writeShellScript "weathr-resume-watcher" ''
          ${pkgs.glib}/bin/gdbus monitor --system \
            --dest org.freedesktop.login1 \
            --object-path /org/freedesktop/login1 |
          while read -r line; do
            case "$line" in
              *"PrepareForSleep (false,)"*)
                ${pkgs.coreutils}/bin/sleep 1
                ${pkgs.systemd}/bin/systemctl --user restart weathr-bg.service
                ;;
            esac
          done
        '';
        Restart = "always";
      };
      Install.WantedBy = [ "sway-session.target" ];
    };

    home.packages = with pkgs; [
      # brightnessctl
      wl-clipboard
    ];

    programs.alacritty = {
      enable = true;
      settings.window.padding = {
        x = config.stylix.fonts.sizes.desktop;  # horizontal padding
        y = config.stylix.fonts.sizes.desktop;  # vertical padding
      };
    };

    # programs.foot = {
    #   enable = true;
    #   # settings.main.pad = config.stylix.fonts.sizes.desktop;
    # };

    programs.satty = {
      enable = true;
      settings = {
        general = {
          floating-hack = true;
          corner-roundness = 0;
          resize.mode = "smart";
          initial-tool = "brush";
          output-filename = "~/Pictures/Screenshots/%Y-%m-%d_%H:%M:%S.png";
        };
        color-palette = {
          palette = let
            colors = config.lib.stylix.colors.withHashtag;
          in [
            colors.red
            colors.green
            colors.yellow
            colors.blue
            colors.magenta
            colors.cyan
          ];
        };
      };
    };

    programs.weathr = {
      enable = true;
      package = pkgs.weathr;
      settings = {
        location = {
          auto = true;
          display = "city";
        };
      };
    };

    programs.swaylock = {
      enable = true;
      package = pkgs.swaylock-plugin;
      settings = let
        mkf = lib.mkForce;
        colors = config.lib.stylix.colors;
      in {
        indicator-radius = 150;
        indicator-thickness = 20;
        ignore-empty-password = true;
        disable-caps-lock-text = true;
        indicator-idle-visible = false;
        daemonize = true;

        inside-color        = mkf "00000000";
        inside-wrong-color  = mkf "00000000";
        inside-clear-color  = mkf "00000000";
        inside-ver-color    = mkf "00000000";
        layout-bg-color     = mkf "00000000";
        layout-border-color = mkf "00000000";
        ring-color          = mkf "00000000";
        bs-hl-color         = mkf colors.magenta;
        ring-clear-color    = mkf colors.magenta;
        ring-ver-color      = mkf colors.yellow;

        command-each = "${pkgs.windowtolayer}/bin/windowtolayer alacritty -e weathr";
      };
    };
  };
}
