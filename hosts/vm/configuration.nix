{ lib, ... }:
let
  forwardPort = hostPort: guestPort: {
    from = "host";
    host.address = "127.0.0.1";
    host.port = hostPort;
    guest.port = guestPort;
  };
in
{
  networking.hostName = "homelab-vm";
  time.timeZone = "Europe/Warsaw";
  i18n.defaultLocale = "pl_PL.UTF-8";

  # Reserve 22 for SFTPGo and use 23 for host administration, as on Contabo.
  services.openssh.ports = [ 23 ];
  networking.firewall.allowedTCPPorts = [ 22 80 443 2222 9090 ];
  services.cockpit.allowed-origins = [ "https://127.0.0.1:9090" ];

  # Unprivileged QEMU forwards high workstation ports to the guest services.
  virtualisation.vmVariant.virtualisation = {
    memorySize = 6144;
    cores = 2;
    diskSize = 40 * 1024;
    graphics = false;
    forwardPorts = [
      (forwardPort 8022 22)
      (forwardPort 8023 23)
      (forwardPort 8080 80)
      (forwardPort 8443 443)
      (forwardPort 2222 2222)
      (forwardPort 9090 9090)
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
