{ pkgs, ... }:
{
  home = {
    username = "frankoslaw";
    homeDirectory = "/home/frankoslaw";
    stateVersion = "26.05";
  };

  programs.home-manager.enable = true;
  home.packages = [ pkgs.fastfetch ];
}
