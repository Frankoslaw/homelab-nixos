# Remaining work

- Verify the encrypted host password file can be decrypted with each host's
  preserved SSH private key. Back up the workstation age key outside Git.
- Boot the VM and check SSH, Tailscale enrollment, tailnet-only Cockpit,
  Fail2Ban, passwordless sudo, and activation before a
  Contabo installation.
- Verify Contabo's `/dev/sda`, `ens18`, IPv4 gateway, and host SSH key before
  reinstalling or deploying. Test the port 23 login through an independent
  console session.
- Transfer the migration repository's runtime environment files and persistent
  data, then validate each service under rootful Podman. Its Compose files are
  development references and its Quadlets were written for rootless Podman.
- Add declarative rootful application units one service at a time after the
  manual deployment works, then migrate them progressively to a dedicated
  rootless account and systemd linger.
