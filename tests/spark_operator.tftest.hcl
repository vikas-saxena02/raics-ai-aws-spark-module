# Offline tests: only the kustomize build is evaluated (no cluster access).
# Every run targets the build data source, so no kustomization_resource is planned.

variables {
  cluster_name     = "test-cluster"
  cluster_endpoint = "https://example.eks.amazonaws.com"
  # Throwaway self-signed CA (CN=raics-ai-test-ca): the provider parses it, nothing connects.
  cluster_ca_certificate = "LS0tLS1CRUdJTiBDRVJUSUZJQ0FURS0tLS0tCk1JSURGekNDQWYrZ0F3SUJBZ0lVWWsvUzBmM05tR3dnUzViazZlUHhzeGJEV2pJd0RRWUpLb1pJaHZjTkFRRUwKQlFBd0d6RVpNQmNHQTFVRUF3d1FjbUZwWTNNdFlXa3RkR1Z6ZEMxallUQWVGdzB5TmpFeU1qRXhNREU0TXpsYQpGdzB6TmpFeU1UZ3hNREU0TXpsYU1Cc3hHVEFYQmdOVkJBTU1FSEpoYVdOekxXRnBMWFJsYzNRdFkyRXdnZ0VpCk1BMEdDU3FHU0liM0RRRUJBUVVBQTRJQkR3QXdnZ0VLQW9JQkFRQ3pFOUVVYmJJS1JPS2V2cUx6Z1FLbFRzVVkKaXFxUjRNaWtSYUxMbDVORERYdk9FQm10cVJYSVhYZ1NEdFBmZlpERTZodkZ0Q1ZuZTFwNFYwYUp0cHZ5TzZCdwpmdjNsME9hemZVYjg0L2x5RmdVcVBxVW9QUE1Jb0hieWF0cWM2L1FhU2s0T1pPaUE2TTd3QkVqWEtXZXppdFBuCmt1K2xFRjJZUC9ka2pBU3VhVEd4UlFOaCtlbXZNK2hpeTA3K3Z1OThFSHVmbHpUQklsUUt6a3hFTVBJaXFzeEgKMENIdkVNWmtzU0VHM1FOc05GUjQxNkFnM2RJbGhjajVnMStheStsYVRuYVpnWUlvZlFBYmlOTTdMRTM0eWh6MApGODlKRTllbzJVc0QyajYyMkM0UVRDYWdZQWJaOWwybzI5RXNod3dSR0lBdUVhZVU2SmtrWHNseTljL1hBZ01CCkFBR2pVekJSTUIwR0ExVWREZ1FXQkJUNkkvMThjTjRNRHIwNHV6SmdWK2F6dzZMck56QWZCZ05WSFNNRUdEQVcKZ0JUNkkvMThjTjRNRHIwNHV6SmdWK2F6dzZMck56QVBCZ05WSFJNQkFmOEVCVEFEQVFIL01BMEdDU3FHU0liMwpEUUVCQ3dVQUE0SUJBUUFNSTRRYXJSRDVmOHRTbUtJd3NtQkhCcUN4WFpMWWVpMUw3dklXQmF4cW1ad3JWbGpsCmEzNkI0ak9SWTVneVo3U201TDRveDQ4WERWcUpMNzN0WjdNbTFST2ZiNVoxS0dwMU80dXBNbzBvR0tGZlVERjgKeWhaOGxnSWc3SUowSUJnelVueC9pN2E2UzY5Mk5mekFBR0hPY0Z3ZVJSS0t1TzF4MU5ZSTZuaVNGM1FFZWJ0YQpRMWIvTlp3emtzQW9ZelBoVFkwZFBWNHFXUzFPV0pscEF1Y1V3eHprUitYR29ZTjN0RDFYbjc0enlxbVJMbmJPCjg2cmh0MXNpWmpLUUlyYmw0enEvaUxrT0dSSmlhZXMxN2dzc1FsUWl2VkpjTkdWc3J1NlJjNFpBRFV4ZEUzbTAKM0o3UGpHazdqQWtiV084bzVlSlc4eXNvbm16MVZNekVpR1dPCi0tLS0tRU5EIENFUlRJRklDQVRFLS0tLS0K"
}

run "renders_pinned_version" {
  command = plan
  plan_options {
    target = [data.kustomization_build.spark_operator]
  }

  assert {
    condition     = strcontains(data.kustomization_build.spark_operator.manifests["apps/Deployment/spark-operator/spark-operator-controller"], "ghcr.io/kubeflow/spark-operator/controller:2.6.1")
    error_message = "Controller image must be 2.6.1; re-run scripts/render.sh and update this test when bumping"
  }
}

run "crds_and_namespace_apply_first" {
  command = plan
  plan_options {
    target = [data.kustomization_build.spark_operator]
  }

  assert {
    condition = alltrue([
      for crd in ["sparkapplications", "scheduledsparkapplications", "sparkconnects"] :
      contains(data.kustomization_build.spark_operator.ids_prio[0], "apiextensions.k8s.io/CustomResourceDefinition/_/${crd}.sparkoperator.k8s.io")
    ])
    error_message = "All three Spark CRDs must be in priority 0"
  }

  assert {
    condition     = contains(data.kustomization_build.spark_operator.ids_prio[0], "_/Namespace/_/spark-operator")
    error_message = "The spark-operator Namespace must be in priority 0"
  }
}

run "istio_sidecar_disabled_on_operator" {
  command = plan
  plan_options {
    target = [data.kustomization_build.spark_operator]
  }

  assert {
    condition = alltrue([
      for d in ["spark-operator-controller", "spark-operator-webhook"] :
      yamldecode(data.kustomization_build.spark_operator.manifests["apps/Deployment/spark-operator/${d}"]).spec.template.metadata.labels["sidecar.istio.io/inject"] == "false"
    ])
    error_message = "Controller and webhook pods must not get an Istio sidecar (the API server cannot reach a meshed webhook; see #3090)"
  }
}

run "watches_all_namespaces" {
  command = plan
  plan_options {
    target = [data.kustomization_build.spark_operator]
  }

  assert {
    condition     = contains(yamldecode(data.kustomization_build.spark_operator.manifests["apps/Deployment/spark-operator/spark-operator-controller"]).spec.template.spec.containers[0].args, "--namespaces=\"\"")
    error_message = "Controller must watch all namespaces so Profiles created after install are picked up"
  }
}

run "metrics_disabled" {
  command = plan
  plan_options {
    target = [data.kustomization_build.spark_operator]
  }

  assert {
    condition     = !strcontains(data.kustomization_build.spark_operator.manifests["apps/Deployment/spark-operator/spark-operator-controller"], "--enable-metrics=true")
    error_message = "Metrics must stay disabled until the cross-org /metrics AuthorizationPolicy is in place"
  }
}

run "profile_users_can_use_spark_crds" {
  command = plan
  plan_options {
    target = [data.kustomization_build.spark_operator]
  }

  assert {
    condition     = contains(flatten([for r in yamldecode(data.kustomization_build.spark_operator.manifests["rbac.authorization.k8s.io/ClusterRole/_/kubeflow-spark-edit"]).rules : r.resources]), "sparkconnects")
    error_message = "kubeflow-spark-edit must grant sparkconnects so Profile users can create SparkConnect"
  }

  assert {
    condition     = yamldecode(data.kustomization_build.spark_operator.manifests["rbac.authorization.k8s.io/ClusterRole/_/kubeflow-spark-edit"]).metadata.labels["rbac.authorization.kubeflow.org/aggregate-to-kubeflow-edit"] == "true"
    error_message = "kubeflow-spark-edit must aggregate into kubeflow-edit"
  }
}

run "cluster_scoped_objects_have_no_namespace" {
  command = plan
  plan_options {
    target = [data.kustomization_build.spark_operator]
  }

  assert {
    condition = alltrue([
      for id in data.kustomization_build.spark_operator.ids :
      strcontains(id, "/_/")
      if can(regex("/(Namespace|ClusterRole|ClusterRoleBinding|CustomResourceDefinition|MutatingWebhookConfiguration|ValidatingWebhookConfiguration)/", id))
    ])
    error_message = "Cluster-scoped objects must not set metadata.namespace (kbst/kustomization rejects them at plan time)"
  }
}
