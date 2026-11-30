{ config, pkgs, ... }:
{
  # nixpkgs' module rather than niri-flake: niri-flake still pins niri 25.08 and
  # its settings schema lacks blur/background-effect (26.04). The config itself
  # is plain KDL in home/niri/config.kdl.
  programs.niri.enable = true;

  environment.systemPackages = with pkgs; [
    xwayland-satellite # niri spawns it on demand for X11 apps (Steam, ...)
    wdisplays # GUI output config, like a graphical xrandr
  ];
}
