{ pkgs, ... }:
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
