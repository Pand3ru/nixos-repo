{ config, pkgs, inputs, systemSettings, userSettings, ... }:

# GNOME session only; everything session-independent lives in desktop.nix.
{
  services.displayManager.defaultSession = "gnome";
  services.desktopManager.gnome.enable = true;

  environment.systemPackages = with pkgs.gnomeExtensions; [

    # Remember to update them in the "Extensions" application
    focus # https://github.com/scaryrawr/gnome-focus
    wiggle
    paperwm
    caffeine
    just-perfection
    clipboard-history
    workspace-indicator
    blur-my-shell
    gsconnect
    dash-to-dock
    user-themes
    arcmenu
  ];

  environment.gnome = {
    # List is here:
    # https://wiki.nixos.org/wiki/GNOME#Excluding_GNOME_Applications
    # https://discourse.nixos.org/t/howto-disable-most-gnome-default-applications-and-what-they-are
    # https://github.com/NixOS/nixpkgs/blob/nixos-unstable/nixos/modules/services/desktop-managers/gnome.nix#L449-L471
    excludePackages = with pkgs; [
      gnome-tour

      gnome-music
      gnome-weather
      gnome-characters
      gnome-console

      geary # Mail client
      totem # Video player
      epiphany # Web browser
      seahorse # Password manager

      decibels # Audio Player
      showtime # Video Player
    ];
  };
}
