terraform {
  required_version = ">= 1.7"

  required_providers {
    kustomization = {
      source = "kbst/kustomization"
      # Exact pin: 0.9.8 changes the resource diff format and forces mass replacement.
      version = "0.9.7"
    }
  }
}
