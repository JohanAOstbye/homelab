# The whole tailnet policy file. tofu owns it: changes in the admin console are overwritten.
resource "tailscale_acl" "this" {
  acl = file("${path.module}/tailscale-policy.hujson")
}

import {
  to = tailscale_acl.this
  id = "acl"
}
