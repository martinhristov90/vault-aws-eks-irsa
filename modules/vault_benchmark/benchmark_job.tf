# Vault benchmark job
resource "kubernetes_job_v1" "demo" {
  metadata {
    name      = "vault-benchmark"
    namespace = var.namespace
  }
  spec {
    template {
      metadata {
        annotations = {
          "checksum/config" = sha256(jsonencode(kubernetes_config_map_v1.vault-benchmark-config.data))
        }
      }
      spec {
        # Wait until Vault is unsealed and active before starting the benchmark.
        # Polls /v1/sys/health with perfstandbyok=true so both active and standby
        # nodes return 200. Uses the internal CA cert for proper TLS verification.
        init_container {
          name    = "wait-for-vault"
          image   = "curlimages/curl:8.7.1"
          command = ["/bin/sh", "-c"]
          args    = ["until curl -sf --cacert /vault-ca/ca.crt 'https://${local.vault_service_name}.${var.namespace}:8200/v1/sys/health?perfstandbyok=true&standbyok=true' > /dev/null 2>&1; do echo 'waiting for Vault to become active...'; sleep 5; done; echo 'Vault is ready'"]
          volume_mount {
            mount_path = "/vault-ca"
            name       = "vault-ca"
            read_only  = true
          }
        }
        # Creates the Vault namespaces (Vault Enterprise only) before the benchmark runs.
        # Idempotent: an already existing namespace is not treated as an error.
        dynamic "init_container" {
          for_each = var.namespace_count > 0 ? [1] : []
          content {
            name    = "create-namespaces"
            image   = "curlimages/curl:8.7.1"
            command = ["/bin/sh", "-c"]
            args = [<<-EOT
              TOKEN=$(cat /vault-root-creds/root_token | tr -d '\n')
              for ns in ${join(" ", local.benchmark_namespaces)}; do
                until code=$(curl -s -o /tmp/ns.out -w '%%{http_code}' --cacert /vault-ca/ca.crt -H "X-Vault-Token: $TOKEN" -X POST "https://${local.vault_service_name}.${var.namespace}:8200/v1/sys/namespaces/$ns") && [ "$code" != "000" ]; do
                  echo "Vault not reachable, retrying..."; sleep 2
                done
                case "$code" in
                  2*) echo "namespace $ns ready" ;;
                  *) if grep -qi "already exists\|existing" /tmp/ns.out; then echo "namespace $ns already exists"; else echo "failed to create namespace $ns (HTTP $code): $(cat /tmp/ns.out)"; exit 1; fi ;;
                esac
              done
            EOT
            ]
            volume_mount {
              mount_path = "/vault-ca"
              name       = "vault-ca"
              read_only  = true
            }
            volume_mount {
              mount_path = "/vault-root-creds"
              name       = "vault-root-creds"
              read_only  = true
            }
          }
        }
        container {
          name  = "vault-benchmark"
          image = "hashicorp/vault-benchmark:latest"
          # Read the root token from the mounted secret at runtime, trim the
          # trailing newline, export it as VAULT_TOKEN, then run the benchmark.
          command = ["/bin/sh", "-c"]
          # With namespace_count > 0, one vault-benchmark process per namespace config is started in parallel.
          args = [var.namespace_count > 0 ? "export VAULT_TOKEN=$(cat /vault-root-creds/root_token | tr -d '\\n') && for f in /config/${var.namespace_prefix}-*.hcl; do vault-benchmark run -config=$f & done; wait" : "export VAULT_TOKEN=$(cat /vault-root-creds/root_token | tr -d '\\n') && vault-benchmark run -config=/config/k8s.hcl"]
          volume_mount {
            mount_path = "/config"
            name       = "vault-benchmark-configmap"
          }
          volume_mount {
            mount_path = "/vault-ca"
            name       = "vault-ca"
            read_only  = true
          }
          volume_mount {
            mount_path = "/vault-root-creds"
            name       = "vault-root-creds"
            read_only  = true
          }
          resources {
            limits = {
              memory = "3Gi"
              cpu    = "1700m"
            }
            requests = {
              memory = "2Gi"
              cpu    = "1"
            }
          }
        }
        restart_policy = "Never"
        volume {
          name = "vault-benchmark-configmap"
          config_map {
            name = "vault-benchmark-configmap"
          }
        }
        volume {
          name = "vault-ca"
          secret {
            secret_name = "vault-server-tls"
            items {
              key  = "ca.crt"
              path = "ca.crt"
            }
          }
        }
        volume {
          name = "vault-root-creds"
          secret {
            secret_name = var.root_token_secret_name
            items {
              key  = "root_token"
              path = "root_token"
            }
          }
        }
      }
    }
    backoff_limit = 0
  }
  wait_for_completion = false
  depends_on          = [kubernetes_config_map_v1.vault-benchmark-config]

  lifecycle {
    replace_triggered_by = [
      kubernetes_config_map_v1.vault-benchmark-config
    ]
  }
}