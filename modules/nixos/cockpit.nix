{ lib, pkgs, ... }:
{
  services.cockpit = {
    enable = true;
    port = 9090;
    plugins = with pkgs; [ cockpit-files cockpit-podman ];
    # Let Cockpit check each browser against the requested host. The NixOS
    # module otherwise writes a localhost-only Origins list by default.
    settings.WebService = lib.mkForce {
      AllowUnencrypted = false;
      LoginTo = false;
    };
  };
}
