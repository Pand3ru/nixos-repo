{ config, lib, pkgs, userSettings, ... }:
{
  virtualisation.libvirtd = {
    enable = true;
    qemu = {
      package = pkgs.qemu_kvm;
      swtpm.enable = true;
    };
  };

  # The libvirtd module unconditionally puts cloud-hypervisor on virtchd's PATH,
  # and cloud-hypervisor 53.1 is marked insecure (GHSA-v7p5-939x-236r). VMs here
  # run on QEMU, so drop it instead of permitting the insecure package.
  systemd.services.virtchd.path = lib.mkForce [ ];

  programs.virt-manager.enable = true;

  users.users.${userSettings.username}.extraGroups = [ "libvirtd" ];

  environment.systemPackages = with pkgs; [
    virt-viewer
    spice-gtk
  ];
}
