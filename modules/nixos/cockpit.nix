{ pkgs, ... }:
{
  services.cockpit = {
    enable = true;
    port = 9090;
    plugins = [ pkgs.cockpit-files ];
    settings.WebService.LoginTo = false;
  };
}
