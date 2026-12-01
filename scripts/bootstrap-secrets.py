#!/usr/bin/env python3
"""Encrypt the blank secrets template for the desktop and one host."""

import argparse
import os
from pathlib import Path
import re
import shlex
import subprocess
import sys


ROOT = Path(__file__).resolve().parent.parent
TEMPLATE = ROOT / "secrets" / "template.yaml"
HOSTNAME = re.compile(r"[A-Za-z0-9][A-Za-z0-9.-]*\Z")


def run(command, *, input_text=None, env=None):
    result = subprocess.run(
        command, input=input_text, text=True, capture_output=True, env=env, check=False
    )
    if result.returncode:
        raise RuntimeError(f"{command[0]} failed: {result.stderr.strip()}")
    return result.stdout.strip()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("hostname", help="NixOS networking.hostName")
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument(
        "--target", help="SSH login for the machine, e.g. frankoslaw@server"
    )
    source.add_argument(
        "--host-key", type=Path, help="machine's SSH Ed25519 host public key file"
    )
    config_home = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))
    default_key_file = Path(
        os.environ.get("SOPS_AGE_KEY_FILE", config_home / "sops/age/keys.txt")
    )
    parser.add_argument("--key-file", type=Path, default=default_key_file)
    args = parser.parse_args()
    if not HOSTNAME.fullmatch(args.hostname) or ".." in args.hostname:
        parser.error("invalid hostname")

    output = ROOT / "secrets" / f"{args.hostname}.sops.yaml"

    # Read the target's real host key. SSH must already trust the target host.
    if args.host_key:
        public_key = args.host_key.read_text().strip()
    else:
        ssh_options = shlex.split(os.environ.get("NIX_SSHOPTS", ""))
        public_key = run(
            [
                "ssh",
                "-o", "BatchMode=yes",
                "-o", "StrictHostKeyChecking=yes",
                *ssh_options,
                args.target,
                "cat /etc/ssh/ssh_host_ed25519_key.pub",
            ]
        )
    if len(public_key.splitlines()) != 1 or not public_key.startswith("ssh-ed25519 "):
        raise ValueError("expected one SSH Ed25519 host public key")
    host_recipient = run(["ssh-to-age"], input_text=public_key + "\n")

    # The desktop identity stays outside this repository and the Nix store.
    key_file = args.key_file.expanduser()
    if not key_file.exists():
        if output.exists():
            raise ValueError(
                f"{output} exists but {key_file} is missing; restore the desktop key"
            )
        key_file.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
        os.chmod(key_file.parent, 0o700)
        run(["age-keygen", "-o", str(key_file)])
    local_recipient = run(["age-keygen", "-y", str(key_file)])
    recipients = {local_recipient, host_recipient}
    if len(recipients) != 2:
        raise ValueError("desktop and machine recipients must be different keys")

    # Never replace an existing file or silently drop a recipient.
    if output.exists():
        actual = set(re.findall(r"recipient:\s*(age1[0-9a-z]+)", output.read_text()))
        if not recipients <= actual:
            raise ValueError(
                f"{output} does not include both current recipients; rekey it with sops"
            )
        print(f"{output} already has both recipients; no changes made")
        return

    # Keep the source template blank so it cannot leak secret values into Git.
    template = TEMPLATE.read_text()
    fields = [
        line.strip()
        for line in template.splitlines()
        if line.strip() and not line.lstrip().startswith("#")
    ]
    if fields != ['frankoslaw-password: ""']:
        raise ValueError(f"{TEMPLATE} must contain only the blank password field")

    # Encrypt the template; the user fills its encrypted copy with SOPS.
    env = os.environ.copy()
    env["SOPS_AGE_KEY_FILE"] = str(key_file)
    ciphertext = run(
        [
            "sops", "--encrypt",
            "--input-type", "yaml",
            "--output-type", "yaml",
            "--age", ",".join(sorted(recipients)),
            "/dev/stdin",
        ],
        input_text=template,
        env=env,
    )

    # O_EXCL prevents an accidental overwrite if another process created the file.
    output.parent.mkdir(parents=True, exist_ok=True)
    descriptor = os.open(output, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(descriptor, "w") as file:
        file.write(ciphertext + "\n")
    print(f"Created {output} from the blank template with both recipients")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, RuntimeError) as error:
        sys.exit(f"bootstrap-secrets: {error}")
