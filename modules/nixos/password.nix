{ config, pkgs, ... }:
{
  sops.defaultSopsFile = ../../secrets/${config.networking.hostName}.sops.yaml;
  sops.defaultSopsFormat = "yaml";
  sops.secrets.frankoslaw-password.neededForUsers = true;
  users.users.frankoslaw.hashedPasswordFile = config.sops.secrets.frankoslaw-password.path;

  # Reject a blank template or plain password before NixOS updates accounts.
  system.activationScripts.validateAdminPassword = {
    deps = [ "setupSecretsForUsers" ];
    text = ''
      if ! ${pkgs.gnugrep}/bin/grep -Eq '^\$y\$[^$[:space:]]+\$[^$[:space:]]+\$[^$[:space:]]+$' ${config.sops.secrets.frankoslaw-password.path}; then
        echo "The administrator password secret must contain a yescrypt hash" >&2
        exit 1
      fi
    '';
  };
  system.activationScripts.users.deps = [ "validateAdminPassword" ];
}
