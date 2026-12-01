{ ... }:
let
  authorizedKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBF33ot7xAbxecd448QL+WHJvZCR/15GVtktgX0dhXgr frano@DESKTOP-OMN418K";
in
{
  # Keep account passwords and membership in sync with the declared config.
  users.mutableUsers = false;

  users.users.frankoslaw = {
    isNormalUser = true;
    description = "Homelab administrator";
    extraGroups = [ "wheel" ];
    openssh.authorizedKeys.keys = [ authorizedKey ];
  };

  users.users.root.hashedPassword = "!";

  # Keep wheel password protected; only this administrator has passwordless sudo.
  security.sudo.extraRules = [
    {
      users = [ "frankoslaw" ];
      commands = [
        {
          command = "ALL";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    users.frankoslaw = import ../../home/frankoslaw.nix;
  };
}
