{ config, pkgs, ... }:

# Session-independent desktop base, shared by GNOME and niri. GNOME used to
# pull most of this in implicitly.
{
  services.logind.settings.Login = {
    HandleLidSwitch = "suspend";
    HandleLidSwitchDocked = "ignore";
  };

  # Needed so espanso can inject its replacements on Wayland.
  hardware.uinput.enable = true;

  services.displayManager.gdm.enable = true;
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.gdm.enableGnomeKeyring = true;
  services.gvfs.enable = true;
  services.gnome.localsearch.enable = true; # Nautilus search

  networking.networkmanager.enable = true;
  services.upower.enable = true;
  services.accounts-daemon.enable = true;
  services.geoclue2.enable = true;
  programs.dconf.enable = true;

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
    unzip
    unrar
    vim
    wget
    gnome-network-displays
    openh264 # this seems to maybe be related to gnome-network-displays
  ];
}
