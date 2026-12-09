# Creating a service with predictable name (the name of services depends on the name of the Helm release) to be used for Vault benchmark tool
resource "kubernetes_service_v1" "vault_benchmark" {
  metadata {
    name      = local.vault_service_name
    namespace = var.namespace
  }
  spec {
    # With namespaces enabled, only the active node is targeted. The benchmark enables a mount and writes to it
    # right after, and a performance standby may not have replicated the new mount yet, answering
    # 404 "no handler for route" locally instead of forwarding. The label is maintained by Vault's K8S service registration.
    selector = merge({
      "app.kubernetes.io/instance" = var.vault_release_name,
      "app.kubernetes.io/name"     = "vault",
      "component"                  = "server"
    }, var.namespace_count > 0 ? { "vault-active" = "true" } : {})
    session_affinity = "ClientIP"
    port {
      port        = 8200
      target_port = 8200
    }
    type = "ClusterIP"
  }
}