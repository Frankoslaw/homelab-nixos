{ ... }:
{
  # Compressed swap gives small hosts room to absorb short memory spikes.
  zramSwap.enable = true;

  # Keep a week of generations for rollback without growing the store
  # indefinitely on machines that receive frequent deployments.
  nix.gc = {
    automatic = true;
    dates = "weekly";
    randomizedDelaySec = "1h";
    options = "--delete-older-than 7d";
  };

  services.journald.extraConfig = ''
    SystemMaxUse=512M
  '';
}
