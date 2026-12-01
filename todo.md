# Base cleanup before adding services

Goal: a small, reproducible NixOS base that boots, accepts SSH, decrypts the
administrator password, and deploys reliably. Add Podman, Traefik, Tailscale,
and application services only after that baseline works on both hosts.

## 1. Make accounts and secrets safe to deploy

- [x] Replace each `frankoslaw-password` value with a **yescrypt hash**, not a
  plaintext password or the blank template value. Both current values were
  checked without printing them.
- [ ] Verify each encrypted host file can be decrypted by its host key as well
  as the desktop key.
- [ ] If hiding the administrator name and SSH public key from the public Git
  repository is still required, move those evaluation-time values to a private
  Nix file in the secrets submodule. SOPS decryption happens too late to define
  a declarative NixOS account or its authorized keys.
- [x] Remove the `builtins.readFile`/`hasInfix` password detection in
  `flake/nixos.nix`. The password module is imported explicitly on both hosts.
  Activation checks the decrypted value before updating user accounts.
- [ ] Confirm the host SSH private keys used by sops-nix survive rebuilds and
  reinstalls, and are available before `neededForUsers` runs. Back up the
  desktop age key outside Git.
- [ ] Verify `frankoslaw` can SSH in and run password-protected `sudo` on
  Contabo and the VM. Verify deploy-rs prompts for sudo and can activate and
  roll back without passwordless wheel access. Keep root SSH login disabled.

## 2. Reduce the base to what both hosts need

- [ ] Remove the broken Forgejo, PostgreSQL, and Traefik imports from
  `home/prod.nix` while stabilizing the base. Keep their files as drafts or
  reintroduce them only when each service has a working configuration and
  runtime secrets. The current Forgejo database password is hardcoded in Nix.
- [ ] Move `prod`, linger, subordinate IDs, and Podman out of shared
  `modules/nixos/users.nix` and `base.nix`. Add them back in a dedicated
  service module when rootless containers are actually needed on a host.
- [ ] Remove `quadlet-nix` from the VM and flake inputs until container units
  are ready. Reassess Home Manager at the same time: it currently adds little
  to the base beyond `fastfetch` and the broken service drafts.
- [ ] Keep Cockpit and its firewall opening out of the baseline VM if it is
  not needed for base testing. Review its `AllowUnencrypted` setting before
  enabling it on any reachable interface.
- [ ] Keep host-specific settings in `hosts/*`: disk layouts, bootloaders,
  networking, VM port forwards, and `system.stateVersion`. Remove the shared
  fallback hostname and state version from `base.nix`; set each host explicitly.
- [ ] Audit `nix.settings.trusted-users`, `podman` in `systemPackages`, and the
  long locale list. Keep each only if a current base workflow requires it.

## 3. Simplify the flake and operator workflow

- [ ] Once the base is stable, consider replacing `flake-parts` and the
  `systems` input with a plain `flake.nix`: this repo has two NixOS hosts, one
  dev shell, and one deploy target. Remove exported `nixosModules` that no
  other flake consumes. Keep `disko`, `sops-nix`, and deploy-rs where they serve
  the actual install and deployment workflow.
- [ ] Keep `justfile` limited to a few repeatable commands: bootstrap a host
  secret, evaluate/check, build the VM, and deploy Contabo. Avoid wrappers for
  commands that are already clear and rarely used.
- [ ] Update `README.md` to describe the resulting base only. Move future
  service plans out of the current-state section, and remove install or VM
  instructions that no longer match the tested workflow.
- [ ] Review staged versus working-tree changes in the secrets submodule,
  then commit encrypted files and the submodule pointer together. Do not
  deploy a configuration whose referenced secret file is missing from the
  flake source.

## Done when

- [ ] `nix flake check` and both NixOS system evaluations pass from a clean
  checkout with initialized submodules.
- [ ] The VM boots with the declared disk and login settings; Contabo has a
  tested SSH, sudo, secret decryption, and deploy-rs path.
- [ ] No broken service, test credential, or open service port is enabled by
  the shared base. New services can be added one at a time as host modules.
