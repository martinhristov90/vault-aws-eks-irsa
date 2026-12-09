variable "namespace" {
  description = "K8S namespace where the Vault benchmark resources will be deployed"
  type        = string
}

variable "root_token_secret_name" {
  description = "Name of the K8S secret that holds the Vault root token (key: root_token)"
  type        = string
  default     = "vault-root-creds"
}

variable "vault_release_name" {
  description = "Name of the Vault Helm release — used to build the StatefulSet selector label (app.kubernetes.io/instance)"
  type        = string
}

variable "namespace_count" {
  description = "Number of Vault Enterprise namespaces to create and benchmark. When > 0, an AppRole auth method (approle_auth test) and a KV v2 secrets engine (kvv2_write test) are created inside each namespace (one vault-benchmark process per namespace). When 0, the single root-namespace benchmark config is used"
  type        = number
  default     = 0

  validation {
    condition     = var.namespace_count >= 0 && var.namespace_count == floor(var.namespace_count)
    error_message = "namespace_count must be a whole number greater than or equal to 0"
  }
}

variable "namespace_prefix" {
  description = "Prefix of the Vault namespaces to create, namespaces are named <prefix>-1 ... <prefix>-N"
  type        = string
  default     = "bench-ns"
}

variable "workers_per_namespace" {
  description = "Number of vault-benchmark workers for each namespace process, kept low as one process per namespace runs in the same container"
  type        = number
  default     = 2
}

locals {
  vault_service_name   = "vault-benchmark-service"
  benchmark_namespaces = [for i in range(1, var.namespace_count + 1) : "${var.namespace_prefix}-${i}"]
}





