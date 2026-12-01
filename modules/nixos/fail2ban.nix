{ ... }:
{
  services.fail2ban = {
    enable = true;
    maxretry = 3;
    bantime = "48h";
    jails.sshd.settings.findtime = "10m";
  };
}
