# Key provider (with passphrase) comes from env TF_ENCRYPTION, kept in .env.sops:
#   TF_ENCRYPTION=key_provider "pbkdf2" "main" { passphrase = "<min 16 chars>" }
terraform {
  encryption {
    method "aes_gcm" "main" {
      keys = key_provider.pbkdf2.main
    }

    state {
      method   = method.aes_gcm.main
      enforced = true
    }

    plan {
      method   = method.aes_gcm.main
      enforced = true
    }
  }
}
