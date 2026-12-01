# NixOS homelab

This flake defines a small NixOS base for a local VM and the Contabo VPS.
Contabo runs rootful Podman so the containers in the separate
`homelab-migration/homelab-2026` repository can be deployed manually. Container
definitions will move into this flake later.

## Layout and checks

- `modules/nixos/` contains shared SSH, account, password, and small-host
  resource settings, plus the Contabo container and libvirt modules.
- `hosts/vm/` and `hosts/contabo/` contain host hardware, disks, and networking.
- `secrets/` is a private Git submodule with encrypted host password hashes.
- `flake/deploy.nix` configures deploy-rs for Contabo.

Initialize the submodule after cloning, then evaluate both hosts:

```sh
git submodule update --init
nix flake check --no-build
nix eval --raw .#nixosConfigurations.homelab-contabo.config.system.build.toplevel.drvPath
nix eval --raw .#nixosConfigurations.vm.config.system.build.toplevel.drvPath
```

The VM can be built with `nix build .#nixosConfigurations.vm.config.system.build.vm`
and launched using `./result/bin/run-homelab-vm-vm`. Its guest firewall opens
TCP 22, 23, 80, 443, and 2222. Host SSH listens on guest port 23; port 22 is
reserved for SFTPGo. QEMU forwards workstation loopback ports 8022, 8023,
8080, 8443, and 2222 to those guest ports respectively. For example, use
`ssh -p 8023 frankoslaw@127.0.0.1` for the VM host. Cockpit has no QEMU port
forward and is accessible through Tailscale after enrollment. The VM uses a
generated disk; its Disko layout is for a separate installation to `/dev/vda`.

Both hosts use zstd-compressed zram swap capped at half of RAM, keep the system
journal within 512 MiB, and collect Nix generations older than 7 days once a
week. This gives small machines room for temporary memory spikes while keeping
disk use bounded.

## Administrator secrets

Both hosts use a yescrypt hash in `secrets/<hostname>.sops.yaml` for the
`frankoslaw` password. It is used for Cockpit login; sudo is passwordless for
`frankoslaw` only. Root password login and root SSH login are disabled. The
encrypted files have two
age recipients: the workstation key at `~/.config/sops/age/keys.txt` and the
host's SSH Ed25519 host key. Back up the workstation key and preserve each
host's SSH private key across reinstalls. Rekey the encrypted file if a host
key changes.

`.envrc` sets `SOPS_AGE_KEY_FILE`. To bootstrap a new host secret using an
already trusted host key, run:

```sh
NIX_SSHOPTS='-p 23' just bootstrap-secrets homelab-contabo frankoslaw@158.220.101.151
```

For a VM, copy `/etc/ssh/ssh_host_ed25519_key.pub` from the guest to a local
file and run `just bootstrap-secrets-from-key homelab-vm <public-key-file>`.
The bootstrap script encrypts a blank template and never creates a password.
Generate a hash with `nix develop -c mkpasswd -m yescrypt` and edit the
encrypted host file using `nix develop -c sops secrets/<hostname>.sops.yaml`.
Set `frankoslaw-password` to the hash. The existing OS may use a different
SSH port; set `NIX_SSHOPTS` accordingly. Commit encrypted files in the
submodule and then commit its updated pointer here before deploying.

## Host protection and Tailscale

Fail2Ban protects host SSH on port 23 on both hosts. It uses the systemd
journal, bans after three failures within ten minutes, and keeps a ban for
48 hours. The NixOS module follows the declared OpenSSH port automatically.

Tailscale is enabled on both hosts, with UDP 41641 open for direct peer
connections. Enrollment is a one-time interactive action on each host:

```sh
sudo tailscale up
tailscale ip -4
```

Open the login URL printed by `tailscale up` and authorize the host. Tailscale
keeps its machine identity in its local service state. No auth key is embedded
in the flake or committed to the secrets submodule. Preserve the host's
Tailscale state across reinstalls if keeping the same tailnet identity matters.
The host retains its configured DNS resolvers; Tailscale does not replace
`/etc/resolv.conf`.

Cockpit listens on port 9090, but the NixOS firewall allows that port only on
the Tailscale interface. Open `https://<tailscale-ip>:9090/` or the host's
MagicDNS name after enrollment and sign in as `frankoslaw`. Cockpit checks
WebSocket requests against the browser's current host, so the configuration
does not need to list tailnet addresses or names. The public Contabo address
and the VM's QEMU loopback forwards do not expose Cockpit. Its login still
uses the encrypted administrator password even though sudo is passwordless.

## Install and deploy Contabo

The Contabo layout erases `/dev/sda` and creates BIOS, EFI, and ext4 root
partitions. Confirm the disk and preserve any data before installing. The
declared IPv4 address is `158.220.101.151/20` on `ens18`, with gateway
`158.220.96.1`. The initial installer connects to the existing operating
system as root; the installed NixOS host accepts `frankoslaw` on SSH port 23.

```sh
nix run github:nix-community/nixos-anywhere -- \
  --flake path:.#homelab-contabo \
  --build-on remote \
  --target-host root@158.220.101.151
```

The installed public firewall opens TCP 23 for host SSH, 22 for SFTPGo, 80 and
443 for Traefik, and 2222 for Forgejo SSH. Forgejo's web port 3000 remains inside
the container network. Before applying this to an existing NixOS host, keep
an independent console session available and verify SSH access on port 23.

Subsequent deployments build on Contabo and use passwordless sudo:

```sh
nix develop -c deploy .#homelab-contabo
ssh -p 23 frankoslaw@158.220.101.151
```

If the currently running generation still requires a sudo password, apply
this transition from a checkout on Contabo with
`sudo nixos-rebuild switch --flake path:.#homelab-contabo` first. Then confirm
`sudo -n true` succeeds as `frankoslaw` and use deploy-rs for later changes.

## Manual rootful container deployment

The `homelab-2026` Ansible playbooks target an RPM based system and include
Docker installation. Do not apply them to NixOS. Their `podman_user` role and
lingering setup are for a later rootless migration. The current NixOS host
provides rootful Podman and a Docker-compatible socket. General CLI tools,
including `ripgrep`, `rsync`, `unzip`, and `tmux`, are installed in the shared
system profile on both hosts. The container module installs the Docker client,
`docker-compose`, and `podman-compose` as host packages. Home Manager sets
`DOCKER_HOST=unix:///run/podman/podman.sock` for `frankoslaw` and the locked
`prod` account. The administrator's profile also supplies `sops`, `age`, and
`just`. Both users belong to the
`podman` group so they can run Compose directly. Access to this rootful socket
grants effective root control of the host; treat both accounts as privileged.

The host creates the external rootful `proxy` network through
`podman-network-proxy.service` during boot. It is also created when that unit
starts after a configuration switch, so no manual network command is needed.

After transferring the `homelab-2026` repository, its runtime `.env` files,
and its persistent data to the VPS, check the paths and ownership in each
Compose file. From the repository directory, start a stack, for example:

```sh
cd compose/traefik
docker-compose -f compose.yml up -d
```

Open a new login session after deployment so group membership and Home Manager
session variables take effect. Check `docker ps` and
`docker-compose -f compose.yml ps` from that session. The existing Compose
files mount `/var/run/docker.sock`; Podman's Docker socket compatibility link
is `/run/docker.sock`, and NixOS maps `/var/run` to `/run`.

Repeat from each stack's directory after checking its dependencies, data, and
environment. Traefik, Dockge, Diun, Dozzle, and Uptime Kuma mount the
Docker-compatible socket. SFTPGo publishes port 22 and Forgejo publishes
2222. The `compose/` files are described as development references in the
migration repository, while its `quadlets/` files target rootless operation
and include unfinished Traefik socket activation. Review and adapt the
container definitions before relying on them for production; this flake
prepares the host and does not install application units or migrate data.

## QEMU and libvirt

Contabo enables QEMU through libvirt. The `frankoslaw` account belongs to the
`libvirtd` group and can manage system VMs with
`virsh -c qemu:///system list --all`. Reconnect after deployment to pick up
the group membership. Hardware acceleration depends on whether Contabo exposes
`/dev/kvm` to this VPS.
