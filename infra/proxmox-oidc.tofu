# Proxmox login through Keycloak (realm homelab, client proxmox). The public host proxmox.ostbye.dev sits behind Envoy
# Gateway OIDC (deploy/proxmox); root@pam stays on 10.0.0.10:8006 as break-glass.
data "kubernetes_secret_v1" "proxmox_oidc" {
  metadata {
    name      = "core-keycloak-proxmox"
    namespace = "core-keycloak"
  }
}

resource "proxmox_realm_openid" "keycloak" {
  realm      = "keycloak"
  issuer_url = "https://keycloak.ostbye.dev/realms/homelab"
  client_id  = "proxmox"
  # Write-only: the secret stays out of this resource's state. Bump the version after rotating the secret.
  client_key_wo         = data.kubernetes_secret_v1.proxmox_oidc.data["client-secret"]
  client_key_wo_version = 1

  default           = true
  autocreate        = true
  username_claim    = "preferred_username"
  groups_claim      = "groups"
  groups_autocreate = true
  groups_overwrite  = true
}

# PVE names a group created from the claim "<group>-<realm>": the Keycloak group admin becomes admin-keycloak.
resource "proxmox_virtual_environment_group" "keycloak_admin" {
  group_id = "admin-keycloak"
  comment  = "Keycloak group admin"
}

resource "proxmox_acl" "keycloak_admin" {
  path      = "/"
  role_id   = "Administrator"
  group_id  = proxmox_virtual_environment_group.keycloak_admin.group_id
  propagate = true
}
