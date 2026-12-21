locals {
  # kubeconfig for the kustomization provider. Exec auth via `aws eks get-token`,
  # the same as the other RAICS.AI modules. cluster_ca_certificate stays
  # base64-encoded here (kubeconfig expects base64 data).
  kubeconfig = yamlencode({
    apiVersion        = "v1"
    kind              = "Config"
    "current-context" = "eks"
    clusters = [{
      name = var.cluster_name
      cluster = {
        server                       = var.cluster_endpoint
        "certificate-authority-data" = var.cluster_ca_certificate
      }
    }]
    contexts = [{
      name    = "eks"
      context = { cluster = var.cluster_name, user = "aws" }
    }]
    users = [{
      name = "aws"
      user = {
        exec = {
          apiVersion = "client.authentication.k8s.io/v1beta1"
          command    = "aws"
          args       = ["eks", "get-token", "--cluster-name", var.cluster_name]
        }
      }
    }]
  })
}

provider "kustomization" {
  kubeconfig_raw = local.kubeconfig
}
