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
