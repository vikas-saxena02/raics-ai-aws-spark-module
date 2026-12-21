# Spark Operator, installed from manifests rendered out of the upstream Helm
# chart (see scripts/render.sh and VERSION). Applied with the kbst
# kustomization provider in priority order: p0 = Namespace + CRDs,
# p1 = everything else, p2 = webhook configurations (after the webhook
# Deployment and Service exist).

data "kustomization_build" "spark_operator" {
  path = "${path.module}/manifests/overlays/raics"
}

resource "kustomization_resource" "p0" {
  for_each = data.kustomization_build.spark_operator.ids_prio[0]
  manifest = data.kustomization_build.spark_operator.manifests[each.value]
}

resource "kustomization_resource" "p1" {
  for_each = data.kustomization_build.spark_operator.ids_prio[1]
  manifest = data.kustomization_build.spark_operator.manifests[each.value]
  wait     = true

  timeouts {
    create = "5m"
    update = "5m"
  }

  depends_on = [kustomization_resource.p0]
}

resource "kustomization_resource" "p2" {
  for_each = data.kustomization_build.spark_operator.ids_prio[2]
  manifest = data.kustomization_build.spark_operator.manifests[each.value]

  depends_on = [kustomization_resource.p1]
}
