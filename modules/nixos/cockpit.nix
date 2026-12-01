{ lib, pkgs, ... }:
{
  services.cockpit = {
    enable = true;
    port = 9090;
    plugins = [ pkgs.cockpit-files ];
    # Let Cockpit check each browser against the requested host. The NixOS
    # module otherwise writes a localhost-only Origins list by default.
    settings.WebService = lib.mkForce {
      AllowUnencrypted = false;
      LoginTo = false;
    };
  };
}
