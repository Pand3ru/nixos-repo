{ config, lib, pkgs, inputs, ... }:
let
  wallpapers = [
    "10-15-Day-6k.jpg"
    "wallpaper.png"
    "wallpaper2.png"
    "wallpooper.webp"
    "wallhaven-po5o9m.jpg"
    "wallhaven-qr563d.png"
    "wallhaven-rqw21w.jpg"
    "wallhaven-vqrgj8.jpg"
    "wallhaven-zp2mlv.jpg"
  ];
in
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
    # Tie it to the compositor rather than any graphical session
    systemd.target = "niri.service";

    enableSystemMonitoring = true;
    enableCalendarEvents = true; # calendar widget reads khal (see calendar.nix)
    enableDynamicTheming = true; # matugen colors from the wallpaper
  };

  home.file = lib.listToAttrs (map (name: {
    name = "Pictures/Wallpapers/${name}";
    value.source = ../assets/${name};
  }) wallpapers);

  # Standing desk: bar pill and island controls, talks to the proxy in system/desk.nix
  xdg.configFile."dms/plugins/deskControl".source = ./dms/plugins/deskControl;
  home.packages = [
    pkgs.libnotify # its notify-send warns before an auto switch
    # DMS reads card profiles via pactl; without it, outputs on an inactive
    # profile (HDMI while the card is on analog) never show up to pick
    pkgs.pulseaudio
  ];

  # DMS writes its settings (bar, island, theme), the active wallpaper and the
  # niri snippets (outputs, layout, colors, ...) from its GUI, so they can't be
  # read-only store links. Seed them on a fresh install only; existing files are
  # never overwritten. `make dms-pull` copies the live state back into the seed.
  home.activation.dmsSeed = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run cp -r --update=none --no-preserve=mode,ownership ${./dms/seed/config}/. ${config.xdg.configHome}/
    run cp -r --update=none --no-preserve=mode,ownership ${./dms/seed/state}/. ${config.xdg.stateHome}/
  '';
}
