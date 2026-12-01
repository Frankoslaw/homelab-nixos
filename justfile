default:
    @just --list

# Create a host password secret with its SSH host key fetched over SSH.
bootstrap-secrets hostname target:
    nix develop path:. -c python3 scripts/bootstrap-secrets.py "{{hostname}}" --target "{{target}}"

# Create a host password secret from a saved SSH host public key.
bootstrap-secrets-from-key hostname public-key-file:
    nix develop path:. -c python3 scripts/bootstrap-secrets.py "{{hostname}}" --host-key "{{public-key-file}}"
