variable "k8s_cluster_name" {
  type        = string
  description = "Name of K8S cluster in AWS (EKS)"
}

variable "aws_region" {
  type        = string
  description = "AWS region where the EKS cluster is located"
}

variable "sa_name" {
  description = "Name of K8S SA used by the Vault server StatefulSet, it is also set in the Vault's Helm chart"
  default     = "vault-server"
}

variable "vault_namespace" {
  description = "K8S namespace where the Vault instance is deployed (Helm release, secrets, RBAC); it is created by this configuration"
  default     = "vault"
}

variable "consume_pod_namespace" {
  default     = "default"
  description = "K8S namespace of consume pod"
}

variable "consume_pod_sa_name" {
  default     = "demo-sa"
  description = "Name of SA used by consume Pod"
}

variable "vault_helm_chart_version" {
  default     = "0.34.1"
  description = "Version of the Vault helm chart to be used"
}

variable "vault_version" {
  default     = "2.0.4"
  description = "Version of Vault used by the Helm chart"

  validation {
    condition     = can(regex("^([0-9]\\.[0-9]{1,2}?\\.[0-9]{1,2}?)$", var.vault_version))
    error_message = "The version of Vault should be in following format 1.18.2"
  }
}

variable "vault_type" {
  default     = "ent"
  description = "Whether Vault should be OSS or ENT"

  validation {
    condition     = can(regex("^(ent|oss)$", var.vault_type))
    error_message = "The type should be either \"ent\" or \"oss\""
  }
}

variable "vault_replicas" {
  type        = number
  default     = 3
  description = "Number of Vault server pods (Raft voters) in the StatefulSet. Use an odd number (1, 3, 5, 7) to keep Raft quorum healthy"

  validation {
    condition     = var.vault_replicas >= 1 && var.vault_replicas == floor(var.vault_replicas)
    error_message = "vault_replicas must be a whole number greater than or equal to 1"
  }
}

variable "enable_prometheus_servicemonitor" {
  type    = bool
  default = true
}

variable "vault_benchmark_enable" {
  type        = bool
  default     = false
  description = "Deploy the Vault benchmark job (hashicorp/vault-benchmark) as a K8S Job in the Vault namespace. Requires the Vault server to be running and the vault-root-creds secret to be present."
}

variable "vault_benchmark_namespace_count" {
  type        = number
  default     = 0
  description = "Number of Vault Enterprise namespaces the benchmark job creates, each one gets an AppRole auth method (approle_auth test) and a KV v2 secrets engine (kvv2_write test) created by vault-benchmark. 0 keeps the default single root-namespace benchmark. Requires vault_benchmark_enable = true and vault_type = \"ent\""

  validation {
    condition     = var.vault_benchmark_namespace_count >= 0 && var.vault_benchmark_namespace_count == floor(var.vault_benchmark_namespace_count)
    error_message = "vault_benchmark_namespace_count must be a whole number greater than or equal to 0"
  }
}

variable "vault_benchmark_namespace_prefix" {
  type        = string
  default     = "bench-ns"
  description = "Prefix for the namespaces created by the benchmark job, they are named <prefix>-1 ... <prefix>-N"
}

# Variables for Ingress resource and ACM certificate
variable "ingress_enable" {
  type    = bool
  default = true
}

variable "ingress_hosted_zone" {
  type    = string
  default = "mhristov.sbx.hashidemos.io"
}

variable "ingress_lb_name" {
  type    = string
  default = "marti-test-alb-vault-k8s"
}

variable "DEMOROLE_POLICY_ARN" {
  description = "ARN of DEMOROLE to be used by Vault AWS secret engine, used by TF init container"
}

variable "DEMOROLE_ROLE_ARN" {
  description = "Role ARN used by AWS secret, used by TF init container"
}

variable "INFERRED_AWS_REGION" {
  description = "Inferred region for AWS auth method, used by TF init container"
}

variable "BOUND_VPC_IDS" {
  description = "VPC allowed to login, used by TF init container"
}

variable "git_repository" {
  description = "Git repository containing TF configuration to be deployed in EKS"
  default     = "https://github.com/martinhristov90/terraform-aws-k8s-vault-setup"
}