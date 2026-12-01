{ pkgs, ... }:
{
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  time.timeZone = "Europe/Warsaw";
  i18n.defaultLocale = "pl_PL.UTF-8";

  networking.firewall.allowedTCPPorts = [ 22 80 443 2222 ];

  environment.systemPackages = with pkgs; [
    btop
    curl
    fastfetch
    fd
    file
    git
    htop
    jq
    lsof
    nano
    ripgrep
    rsync
    tmux
    tree
    unzip
    vim
    wget
    whois
  ];

  services.openssh = {
    enable = true;
    openFirewall = true;
    # Reserve port 22 for SFTPGo on every homelab host.
    ports = [ 23 ];
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PubkeyAuthentication = true;
      AllowUsers = [ "frankoslaw" ];
    };
  };

  security.sudo.wheelNeedsPassword = true;
}
