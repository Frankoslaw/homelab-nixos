{ lib, ... }:
{
  networking.hostName = "homelab-vm";
  time.timeZone = "Europe/Warsaw";
  i18n.defaultLocale = "pl_PL.UTF-8";

  # Forward guest SSH to workstation loopback for base-system testing.
  virtualisation.vmVariant.virtualisation = {
    memorySize = 6144;
    cores = 2;
    diskSize = 40 * 1024;
    graphics = false;
    forwardPorts = [
      {
        from = "host";
        host.address = "127.0.0.1";
        host.port = 2222;
        guest.port = 22;
      }
    ];
  };

  # The regular VM runner boots its kernel directly and has its own disk image.
  virtualisation.vmVariant.boot.loader.grub.enable = lib.mkForce false;

  boot.loader.grub.device = "/dev/vda";
  boot.loader.grub.devices = lib.mkForce [ "/dev/vda" ];
  boot.loader.grub.enable = true;
  boot.initrd.availableKernelModules = [ "virtio_pci" "virtio_blk" ];
  system.stateVersion = "26.05";
}
