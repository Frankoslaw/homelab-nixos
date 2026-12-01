{ pkgs, ... }:
{
  services.cockpit = {
    enable = true;
    port = 9090;
    plugins = [ pkgs.cockpit-files ];
    allowed-origins = [
      "https://100.*:9090"
      "https://*.ts.net:9090"
    ];
    settings.WebService = {
      AllowUnencrypted = false;
      LoginTo = false;
    };
  };
}
