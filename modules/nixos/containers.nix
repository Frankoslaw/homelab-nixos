{ config, pkgs, ... }:
{
  # Rootful Podman and its Docker-compatible socket support the migration's
  # existing Compose labels and socket mounts. Deploy containers manually.
  virtualisation.podman = {
    enable = true;
    dockerSocket.enable = true;
    defaultNetwork.settings.dns_enabled = true;
  };

  environment.systemPackages = with pkgs; [
    docker-client
    docker-compose
    podman-compose
  ];

  # Compose declares this network as external, so it must exist before a
  # stack is started. Podman stores the network across reboots.
  systemd.services.podman-network-proxy = {
    description = "Create the shared rootful Podman proxy network";
    wantedBy = [ "multi-user.target" ];
    after = [ "podman.socket" ];
    requires = [ "podman.socket" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      podman=${config.virtualisation.podman.package}/bin/podman
      if ! "$podman" network exists proxy; then
        "$podman" network create proxy
      fi
    '';
  };

  users.users.frankoslaw.extraGroups = [ "podman" ];
  home-manager.users.frankoslaw.home.sessionVariables.DOCKER_HOST =
    "unix:///run/podman/podman.sock";

  users.users.prod = {
    isNormalUser = true;
    uid = 1001;
    description = "Production service account";
    hashedPassword = "!";
    extraGroups = [ "podman" ];
  };
  home-manager.users.prod = import ../../home/prod.nix;
}
