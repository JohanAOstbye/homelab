# homelab-root

Cluster repo. ArgoCD pulls apps/ and applies them to the Kubernetes cluster. Terraform manages VM infrastructure.

## Commands

None. Push to main; ArgoCD reconciles apps/ automatically.

## Layout

- **apps/** - ArgoCD application definitions (games.yaml, home.yaml, kuma.yaml, etc.)
- **infra/** - OpenTofu code for VMs (Proxmox backend, state file local).
- **.halvnais/config.yaml** - Platform cluster config (storage, networking, encryption).
- **.sops.yaml** - Secret encryption config (uses SOPS).
- **.yamllint.yaml** - YAML linting rules.
- **.github/workflows/** - GitHub Actions (tofu.yaml runs Terraform plan/apply).

## Conventions and pitfalls

- Apps are suspended in apps/suspended/ and listed in apps/suspended/ subdirectory.
- ArgoCD project must allow cluster-scoped resources (CRD, ClusterRole, ClusterRoleBinding).
- TF state is local (terraform.tfstate in infra/). Ensure this machine has git-crypt or access to .env.sops secrets.
- Each app in apps/ points to a separate repo (games, home) or defines inline resources.
- .halvnais/ config drives platform cluster features (encryption, certificate issuers, persistent storage).

## OpenTofu state encryption

State and plan are encrypted (`infra/encryption.tofu`, pbkdf2 + aes_gcm). Key provider comes from env `TF_ENCRYPTION` (in `infra/.env.sops`; GitHub secret `TF_ENCRYPTION` for CI).
- Lose the passphrase = lose the state. Keep it in a password manager too.
- After the first encrypted apply: remove the `unencrypted` method and `fallback` blocks, the encrypted `terraform.tfstate` and `.backup` are committed to git; keep a second copy off-machine too.

## Human-entered secrets (OpenBao)

`infra/secrets.sops.yaml` (sops, same recipients as `.env.sops`) holds secrets that a person enters. Tofu puts them in the `openbao-seed` Secret, and OpenBao loads them on every start (tofu wins). Edit with `sops infra/secrets.sops.yaml`, then `tofu apply`. Key name = OpenBao KV key, one field `value`. Do not store generated placeholders here.
