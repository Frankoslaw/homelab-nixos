{ ... }:
{
  security.polkit.enable = true;
  virtualisation.libvirtd.enable = true;
  users.users.frankoslaw.extraGroups = [ "libvirtd" ];
}
