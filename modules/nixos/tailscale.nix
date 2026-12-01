{ config, ... }:
{
  services.tailscale = {
    enable = true;
    openFirewall = true;
  };

  networking.firewall.interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts = [ 9090 ];
}
