{ inputs, self, ... }:
{
  flake.deploy.nodes.homelab-contabo = {
    hostname = "158.220.101.151";
    sshUser = "frankoslaw";
    sshOpts = [ "-p" "23" ];
    interactiveSudo = false;
    remoteBuild = true;
    profiles.system = {
      user = "root";
      path = inputs.deploy-rs.lib.x86_64-linux.activate.nixos self.nixosConfigurations.homelab-contabo;
    };
  };

  perSystem = { system, ... }: {
    checks = inputs.deploy-rs.lib.${system}.deployChecks self.deploy;
  };
}
