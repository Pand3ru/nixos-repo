{ config, lib, pkgs, ...}:
{
  # Realtime scheduling for PipeWire; GNOME used to switch this on
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };
}
