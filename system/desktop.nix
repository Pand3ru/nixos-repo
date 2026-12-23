{ config, pkgs, ... }:

# Desktop base under niri + DMS. Most of this used to come implicitly with GNOME.
{
  services.logind.settings.Login = {
    HandleLidSwitch = "suspend";
    HandleLidSwitchDocked = "ignore";
  };

  # greetd instead of GDM: GDM 50 launches the niri session as type x11
  # ("Session never registered, failing") and drops back to the greeter.
  services.greetd = {
    enable = true;
    settings.default_session.command = builtins.concatStringsSep " " [
      "${pkgs.tuigreet}/bin/tuigreet"
      "--time"
      "--remember"
      "--remember-session"
      "--sessions ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions"
    ];
  };
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.greetd.enableGnomeKeyring = true;
  services.gvfs.enable = true;
  services.gnome.localsearch.enable = true; # Nautilus search

  networking.networkmanager.enable = true;
  services.upower.enable = true;
  services.accounts-daemon.enable = true;
  services.geoclue2.enable = true;
  programs.dconf.enable = true;
  services.gnome.glib-networking.enable = true; # TLS for GLib apps (gvfs, Nautilus network shares)
  services.gnome.at-spi2-core.enable = true; # accessibility bus GTK apps expect
  services.hardware.bolt.enable = true; # Thunderbolt device authorization

  # Phone integration (GSConnect replacement), shown in DMS' control center
  programs.kdeconnect.enable = true;

  fonts.enableDefaultPackages = true;
  fonts.packages = [ pkgs.noto-fonts-color-emoji ];

  environment.systemPackages = with pkgs; [
    nautilus
    loupe
    file-roller
    gnome-calculator
    gnome-text-editor
    gnome-disk-utility
    baobab
    papers
    gnome-system-monitor
    unzip
    unrar
    vim
    wget
    gnome-network-displays
    openh264 # this seems to maybe be related to gnome-network-displays
  ];
}
