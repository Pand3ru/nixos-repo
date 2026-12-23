{ config, pkgs, ... }:

# iPad screen mirroring: UxPlay is an AirPlay receiver. Start "AirPlay
# Receiver" from the launcher, then on the iPad pick it under Control
# Center -> Screen Mirroring. Nothing listens while it isn't running.
let
  airplay = pkgs.makeDesktopItem {
    name = "airplay";
    desktopName = "AirPlay Receiver";
    comment = "Mirror the iPad screen (UxPlay)";
    exec = "uxplay -p";
    icon = "video-display";
    categories = [ "AudioVideo" ];
  };
in
{
  environment.systemPackages = [ pkgs.uxplay airplay ];

  # UxPlay announces itself over Avahi (enabled in printing.nix)
  services.avahi.publish = {
    enable = true;
    userServices = true;
  };

  # Fixed ports of `uxplay -p`
  networking.firewall = {
    allowedTCPPorts = [ 7000 7001 7100 ];
    allowedUDPPorts = [ 6000 6001 7011 ];
  };
}
