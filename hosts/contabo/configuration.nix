{ pkgs, ... }:
{
  networking.hostName = "homelab-contabo";
  time.timeZone = "Europe/Warsaw";
  i18n.defaultLocale = "pl_PL.UTF-8";

  # SFTPGo uses public port 22, so the host SSH daemon listens on 23.
  services.openssh.ports = [ 23 ];
  networking.firewall.allowedTCPPorts = [ 22 80 443 2222 ];

  # Rootful Podman and its Docker-compatible socket support the migration's
  # existing Compose labels and socket mounts. Deploy containers manually.
  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
    dockerSocket.enable = true;
    defaultNetwork.settings.dns_enabled = true;
  };
  environment.systemPackages = [ pkgs.podman-compose ];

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
