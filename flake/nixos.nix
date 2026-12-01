{ inputs, ... }:
{
  flake = {
    nixosConfigurations.vm = inputs.nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        inputs.disko.nixosModules.disko
        inputs.sops-nix.nixosModules.sops
        inputs.home-manager.nixosModules.default
        ../modules/nixos/base.nix
        ../modules/nixos/cockpit.nix
        ../modules/nixos/fail2ban.nix
        ../modules/nixos/low-resource.nix
        ../modules/nixos/tailscale.nix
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
        ../modules/nixos/containers.nix
        ../modules/nixos/cockpit.nix
        ../modules/nixos/fail2ban.nix
        ../modules/nixos/libvirt.nix
        ../modules/nixos/low-resource.nix
        ../modules/nixos/tailscale.nix
        ../modules/nixos/users.nix
        ../modules/nixos/password.nix
        ../hosts/contabo/disko.nix
        ../hosts/contabo/hardware-configuration.nix
        ../hosts/contabo/configuration.nix
      ];
    };
  };
}
