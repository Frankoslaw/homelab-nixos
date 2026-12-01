# NixOS homelab

This repository is the shared, reproducible NixOS configuration for the
homelab. It uses [flake-parts](https://flake.parts/) to organize flake outputs,
NixOS modules for shared configuration, [deploy-rs](https://github.com/serokell/deploy-rs)
for transactional SSH deployments, and [sops-nix](https://github.com/Mic92/sops-nix)
for runtime secret decryption.

## Current layout

- `flake.nix` declares and pins the project inputs.
- `flake/` contains flake-parts output modules.
- `modules/nixos/` contains reusable, host-independent NixOS modules.
- `home/` contains Home Manager profiles for the administrator and service account.
- `hosts/vm/` and `hosts/contabo/` each contain `configuration.nix` and
  `disko.nix`; Contabo also has its generated `hardware-configuration.nix`.
- `deploy.nodes.homelab-contabo` targets `158.220.101.151` as `frankoslaw` and
  builds on the VPS.

Add each new machine as a host module with its own disk layout and hardware
configuration.

The shared base enables OpenSSH with public key authentication only and root
login disabled. The `frankoslaw` account is in `wheel`, uses a password for
sudo, and gets `fastfetch` through Home Manager. SSH is restricted to
`frankoslaw` on both hosts; root SSH login is disabled after installation.
Deploy-rs connects as `frankoslaw`. `prod` has
no SSH key authorization. The unprivileged `prod` account has rootless Podman
support, subordinate UID/GID ranges, and systemd linger for persistent
containers; it is not granted sudo access.
Podman is installed system-wide. Cockpit is a separate reusable module and is
currently enabled only on the VM, with the Podman and Files plugins for
browser-based management.

On the VM, the `prod` Home Manager profile declares the rootless
Forgejo/PostgreSQL stack and Traefik with
[quadlet-nix](https://github.com/SEIAROTg/quadlet-nix). Those services are
currently broken and are not enabled on Contabo. The
test database credentials are stored in the Nix store; replace them with
sops-managed secrets before using this configuration beyond VM testing. The
VM has a 40 GiB disk, 6 GiB of memory, and 2 CPU cores. Its Disko layout is
for installation to `/dev/vda`; the usual VM runner uses a generated disk.
QEMU forwards
`127.0.0.1:8080` to Traefik and `127.0.0.1:2222` to Forgejo SSH. Add
`127.0.0.1 forgejo.localhost traefik.localhost` to the host's `/etc/hosts`,
then open `http://forgejo.localhost:8080/` or
`http://traefik.localhost:8080/dashboard/`.
The VM opens in a serial terminal so service status and logs can be copied from
the console.

## Evaluate and run the VM

```sh
nix flake check
nix build .#nixosConfigurations.vm.config.system.build.toplevel
nix build .#nixosConfigurations.vm.config.system.build.vm
./result/bin/run-homelab-vm-vm
```

The last two commands use the standard NixOS QEMU VM build. Run them on a
Linux build machine with QEMU available. The VM forwards Cockpit to
`http://127.0.0.1:9090/` on the workstation.

## Secrets

Encrypted `*.sops.yaml` files live in the `secrets` Git submodule. Each host
file has two age recipients: the desktop key at
`~/.config/sops/age/keys.txt` and that host's SSH Ed25519 host key. The desktop
key is created by the bootstrap script and must be backed up outside this
repository. The host's private SSH key must persist across reinstalls; a new
host key requires rekeying the corresponding sops file before deployment.
`.envrc` exports `SOPS_AGE_KEY_FILE`, and `.sopsrc` points the VS Code SOPS
extension at the same desktop key.

For Contabo, with its SSH host key already trusted in `known_hosts`:

```sh
just bootstrap-secrets homelab-contabo frankoslaw@158.220.101.151
```

For a new host, bootstrap encrypts `secrets/template.yaml`, which contains a
blank `frankoslaw-password` field. It does not create passwords. Running it
again checks both recipients and
does not modify the desktop key or encrypted file. To add the password hash
manually, generate a yescrypt hash, then edit the encrypted file with SOPS:

```sh
nix develop path:. -c mkpasswd -m yescrypt
nix develop path:. -c sops secrets/homelab-contabo.sops.yaml
```

Replace the blank `frankoslaw-password` value with the generated hash in the
decrypted YAML and save it. This field must contain the yescrypt hash, not the
plain password. Save the password itself in your password manager.
Bootstrap preserves existing encrypted host files on reruns.

For a new VM, copy its `/etc/ssh/ssh_host_ed25519_key.pub` to a local file and
run:

```sh
just bootstrap-secrets-from-key homelab-vm ./vm-host-key.pub
```

Edit `secrets/homelab-vm.sops.yaml` with SOPS to add the VM password hash.

The password module is enabled on both hosts. Activation stops before user
accounts are updated if the decrypted value is not a yescrypt hash. Commit
each encrypted file in the submodule, then commit
the updated submodule pointer in this repository before deploying. Keep both
private keys out of Git and the Nix store. Root is locked for password login
on both hosts.

## Deployments

The Contabo Disko layout targets the reported 300 GB `/dev/sda`. It creates a
4 MiB BIOS boot partition, a 512 MiB EFI partition mounted at `/boot`, and an
ext4 root partition using the remaining space. The EFI partition is larger than
the current 106 MiB one so NixOS can retain boot files across generations.
`nixos-anywhere` **erases the entire disk**, including the current Ubuntu
installation and all its data. Partition numbers may differ from the current
`sda1`, `sda14`, and `sda15`.

Before installation, confirm that `/dev/sda` is the intended disk. Contabo uses
`158.220.101.151/20` on `ens18` with gateway `158.220.96.1`. The hardware
configuration is already present. For the first installation, run from the
repository root:

```sh
nix run github:nix-community/nixos-anywhere -- \
  --flake path:.#homelab-contabo \
  --build-on remote \
  --target-host root@158.220.101.151
```

To regenerate hardware settings during a **fresh installation**, add this flag
before `--flake` in the command above:

```sh
--generate-hardware-config nixos-generate-config ./hosts/contabo/hardware-configuration.nix
```

The generated file omits filesystem declarations; Disko supplies `/` and
`/boot`. Review the generated file before committing it. The root SSH address
in the installation command applies to the existing OS or installer only.

For all subsequent deployments, deploy-rs logs in as `frankoslaw`, builds on
Contabo, and prompts for the sudo password to activate the system:

```sh
nix develop path:. -c deploy path:.#homelab-contabo
```

### Changing the administrator password

Deploy-rs asks for the sudo password once and reuses it when confirming the
deployment. A deployment that changes that password can activate successfully
but fail confirmation because the supplied password is no longer valid. The
automatic rollback then restores the previous generation.

Before deploying a changed password hash, set the matching password on the
running host. From the workstation, run:

```sh
ssh -t frankoslaw@158.220.101.151 'sudo passwd frankoslaw'
nix develop path:. -c deploy path:.#homelab-contabo
```

Enter the same new password for `passwd` and at the deploy-rs sudo prompt.
The deployed SOPS hash must have been generated from that password. Keep
deploy-rs rollback enabled for this transition. After deployment, verify
password-protected sudo in a fresh SSH session.

From a clone of this repository on Contabo, `frankoslaw` can also run
`sudo nixos-rebuild switch --flake path:.#homelab-contabo`. Run `fastfetch`
after logging in to confirm the Home Manager profile is active.

The `path:.` flake reference also includes new files before they are added to
Git. Once the files are tracked, `.#homelab-contabo` works as well.
