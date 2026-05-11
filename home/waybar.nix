{ config, pkgs, ... }:

{
  programs.waybar = {
    enable = true;

    settings = {
      mainBar = {
        layer = "top";
        position = "top";
        height = 34;

        modules-left = [ "hyprland/workspaces" ];
        modules-center = [ "clock" ];
        modules-right = [
          "cpu"
          "memory"
          "temperature"
          "network"
          "pulseaudio"
        ];

        clock = {
          format = "{:%Y-%m-%d  %H:%M}";
        };

        cpu = {
          format = "CPU {usage}%";
        };

        memory = {
          format = "RAM {percentage}%";
        };

        temperature = {
          # amdgpu typically exposes a hwmon entry — adjust on the real machine.
          # `ls /sys/class/hwmon/*/name` and pick the one named "amdgpu".
          hwmon-path = "/sys/class/hwmon/hwmon1/temp1_input";
          critical-threshold = 90;
          format = "GPU {temperatureC}°C";
        };

        network = {
          format-wifi = "WiFi {signalStrength}%";
          format-ethernet = "ETH";
          format-disconnected = "NoNet";
        };

        pulseaudio = {
          format = "VOL {volume}%";
          format-muted = "MUTED";
        };
      };
    };

    style = ''
      * {
        font-family: JetBrainsMono Nerd Font;
        font-size: 13px;
      }

      window#waybar {
        background: #1e1e2e;
        color: #cdd6f4;
      }

      #workspaces button.active {
        background: #89b4fa;
        color: black;
      }

      #temperature.critical {
        background: #f38ba8;
        color: black;
      }
    '';
  };
}
