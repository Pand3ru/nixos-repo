{ config, pkgs, inputs, ... }:
{
  # DankMaterialShell: bar, dock, launcher, control center, notifications,
  # OSD, lock/idle, polkit agent and matugen theming for niri.
  imports = [ inputs.dms.homeModules.dank-material-shell ];

  programs.dank-material-shell = {
    enable = true;
    # The flake's own build; the module default rebuilds it against our
    # nixpkgs, which misses their binary cache.
    package = inputs.dms.packages.${pkgs.stdenv.hostPlatform.system}.dms-shell;

    systemd.enable = true;
    # Only start inside niri, not in the GNOME fallback session
    systemd.target = "niri.service";

    enableSystemMonitoring = true;
    enableCalendarEvents = true; # calendar widget reads khal (see calendar.nix)
    enableDynamicTheming = true; # matugen colors from the wallpaper
  };

  home.file."Pictures/Wallpapers/10-15-Day-6k.jpg".source = ../assets/10-15-Day-6k.jpg;
  home.file."Pictures/Wallpapers/wallpaper.png".source = ../assets/wallpaper.png;
  home.file."Pictures/Wallpapers/wallpaper2.png".source = ../assets/wallpaper2.png;
  home.file."Pictures/Wallpapers/wallpooper.webp".source = ../assets/wallpooper.webp;
}
