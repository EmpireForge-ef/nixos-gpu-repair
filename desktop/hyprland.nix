{ config, pkgs, ... }:

{
  programs.hyprland.enable = true;

  services.greetd.enable = true;
  services.greetd.settings = {
    default_session = {
      command = "${pkgs.tuigreet}/bin/tuigreet --cmd start-hyprland";
      user = "greeter";
    };
  };

  environment.systemPackages = with pkgs; [
    kitty
    wofi
    waybar
    wl-clipboard
    grim
    slurp
    swaylock
    tuigreet
    xdg-utils
    xdg-user-dirs
  ];

  xdg.portal.enable = true;
  xdg.portal.extraPortals = with pkgs; [
    xdg-desktop-portal-hyprland
  ];

  security.polkit.enable = true;
  programs.dconf.enable = true;
}
