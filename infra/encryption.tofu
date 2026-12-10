# Key provider (with passphrase) comes from env TF_ENCRYPTION, kept in .env.sops:
#   TF_ENCRYPTION=key_provider "pbkdf2" "main" { passphrase = "<min 16 chars>" }
terraform {
  encryption {
    method "aes_gcm" "main" {
      keys = key_provider.pbkdf2.main
    }

    # TODO: remove this method and both fallback blocks after the first encrypted apply.
    method "unencrypted" "migrate" {}

    state {
      method = method.aes_gcm.main
      fallback {
        method = method.unencrypted.migrate
      }
    }

    plan {
      method = method.aes_gcm.main
      fallback {
        method = method.unencrypted.migrate
      }
    }
  }
}
