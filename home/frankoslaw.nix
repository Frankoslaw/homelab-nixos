{ pkgs, ... }:
{
  home = {
    username = "frankoslaw";
    homeDirectory = "/home/frankoslaw";
    stateVersion = "26.05";
  };

  programs.home-manager.enable = true;
  programs.bash.enable = true;
  home.packages = with pkgs; [
    age
    just
    sops
  ];
}
