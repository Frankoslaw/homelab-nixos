{ ... }:
{
  networking.hostName = "homelab-contabo";

  # deploy-rs builds on this host over SSH as frankoslaw.
  nix.settings.trusted-users = [ "frankoslaw" ];

  # Contabo assigned a static IPv4; DHCP left ens18 with only 169.254.x.x.
  networking.useDHCP = false;
  networking.interfaces.ens18.ipv4.addresses = [
    {
      address = "158.220.101.151";
      prefixLength = 20;
    }
  ];
  networking.defaultGateway = {
    address = "158.220.96.1";
    interface = "ens18";
  };
  networking.nameservers = [ "1.1.1.1" "9.9.9.9" ];
  boot.loader.grub = {
    enable = true;
    device = "/dev/sda";
    efiSupport = true;
    efiInstallAsRemovable = true;
  };
  boot.loader.efi.canTouchEfiVariables = false;
  system.stateVersion = "26.05";
}
