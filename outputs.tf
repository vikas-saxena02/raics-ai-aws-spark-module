output "spark_operator_version" {
  description = "Spark Operator version the vendored manifests were rendered from."
  value       = trimspace(file("${path.module}/VERSION"))
}

output "operator_namespace" {
  description = "Namespace the Spark Operator controller and webhook run in."
  value       = "spark-operator"
}
