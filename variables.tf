variable "cluster_name" {
  description = "EKS cluster name — used for the exec auth token."
  type        = string
}

variable "cluster_endpoint" {
  description = "EKS cluster API endpoint."
  type        = string
}

variable "cluster_ca_certificate" {
  description = "Base64-encoded EKS cluster CA certificate (pass it raw, as EKS returns it)."
  type        = string
}
