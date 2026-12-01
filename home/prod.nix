{ ... }:
{
  home = {
    username = "prod";
    homeDirectory = "/home/prod";
    stateVersion = "26.05";
    sessionVariables.DOCKER_HOST = "unix:///run/podman/podman.sock";
  };

  programs.home-manager.enable = true;
  programs.bash.enable = true;
}
