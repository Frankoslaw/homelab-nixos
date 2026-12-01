{ inputs, ... }:
{
  flake = {
    nixosModules.base = import ../modules/nixos/base.nix;
    nixosModules.users = import ../modules/nixos/users.nix;
    nixosModules.cockpit = import ../modules/nixos/cockpit.nix;

    nixosConfigurations.vm = inputs.nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        inputs.disko.nixosModules.disko
        inputs.sops-nix.nixosModules.sops
        inputs.home-manager.nixosModules.default
        inputs.quadlet-nix.nixosModules.quadlet
        {
          virtualisation.quadlet.enable = true;
          home-manager.sharedModules = [ inputs.quadlet-nix.homeManagerModules.quadlet ];
        }
        ../modules/nixos/base.nix
        ../modules/nixos/users.nix
        ../modules/nixos/password.nix
        ../hosts/vm/disko.nix
        ../hosts/vm/configuration.nix
      ];
    };

    nixosConfigurations.homelab-contabo = inputs.nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        inputs.disko.nixosModules.disko
        inputs.sops-nix.nixosModules.sops
        inputs.home-manager.nixosModules.default
        ../modules/nixos/base.nix
        ../modules/nixos/users.nix
        ../modules/nixos/password.nix
        ../hosts/contabo/disko.nix
        ../hosts/contabo/hardware-configuration.nix
        ../hosts/contabo/configuration.nix
      ];
    };
  };
}
