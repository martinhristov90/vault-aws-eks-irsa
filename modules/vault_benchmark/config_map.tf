resource "kubernetes_config_map_v1" "vault-benchmark-config" {
  metadata {
    name      = "vault-benchmark-configmap"
    namespace = var.namespace
  }
  # vault_token is intentionally absent — it is read at runtime from the
  # vault-root-creds secret mounted at /vault-root-creds/root_token and
  # injected via VAULT_TOKEN so the ConfigMap never holds a stale value.
  data = merge({
    "k8s.hcl" = <<EOF
        # Basic Benchmark config options
        vault_addr = "https://${local.vault_service_name}.${var.namespace}:8200"
        ca_pem_file = "/vault-ca/ca.crt"
        duration = "1h"
        report_mode = "terse"
        random_mounts = true
        cleanup = true
        test "kvv2_write" "static_secret_writes" {
          weight = 50
          config {
            numkvs = 100
            kvsize = 100
          }
        }
        test "approle_auth" "approle_logins" {
          weight = 50
          config {
            role {
              role_name = "benchmark-role"
              token_ttl="168h"
            }
          }
        }
    EOF
    },
    # One config per namespace (only when namespace_count > 0). vault_namespace is a
    # global vault-benchmark option, so each namespace needs its own process/config.
    # The approle_auth test enables an AppRole auth method and the kvv2_write test enables
    # a KV v2 secrets engine inside that namespace.
    {
      for ns in local.benchmark_namespaces : "${ns}.hcl" => <<EOF
        vault_addr = "https://${local.vault_service_name}.${var.namespace}:8200"
        ca_pem_file = "/vault-ca/ca.crt"
        vault_namespace = "${ns}"
        duration = "24h"
        workers = ${var.workers_per_namespace}
        report_mode = "terse"
        random_mounts = true
        cleanup = true
        test "kvv2_write" "static_secret_writes" {
          weight = 50
          config {
            numkvs = 100
            kvsize = 100
          }
        }
        test "approle_auth" "approle_logins" {
          weight = 50
          config {
            role {
              role_name = "benchmark-role"
              token_ttl="168h"
            }
          }
        }
    EOF
  })
}