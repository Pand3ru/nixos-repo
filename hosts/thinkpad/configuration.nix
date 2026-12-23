{ config, pkgs, lib, inputs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../system/bios.nix
    ../../system/bootloader.nix
    ../../system/disks.nix
    ../../system/firewall.nix
    ../../system/flatpak.nix
    ../../system/desktop.nix
    ../../system/niri.nix
    ../../system/locale.nix
    ../../system/steam.nix
    ../../system/shell.nix
    ../../system/networking.nix
    ../../system/touchpad.nix
    ../../system/power.nix
    ../../system/sound.nix
    ../../system/user.nix
    ../../system/nh.nix
    ../../system/man.nix
    ../../system/sudo.nix
    ../../system/printing.nix
    ../../system/podman.nix
    ../../system/infosecvms.nix
    ../../system/localsend.nix
    ../../system/airplay.nix

    # not in hm :(
    ../../system/wireshark.nix

    # I am still looking for reasons. Until then, no
    #../../system/ssh.nix 
  ];

  networking.firewall = rec {
    allowedTCPPortRanges = [ { from = 1714; to = 1764; } ];
    allowedUDPPortRanges = allowedTCPPortRanges;
  };

  nixpkgs.overlays = [
    inputs.nix-vscode-extensions.overlays.default
  ];

  nixpkgs.config.allowUnfree = true;
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  # Prebuilt DMS / Dux Calendar
  nix.settings.extra-substituters = [ "https://nix-cache.duxlabs.dev" ];
  nix.settings.extra-trusted-public-keys = [ "dux-1:lrBykuzHKu9F6WsCbK83C9/uOrfqUY1kflRZtrUcMF0=" ];
  system.stateVersion = "25.11";
}
