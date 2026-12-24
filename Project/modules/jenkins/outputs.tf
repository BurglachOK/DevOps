output "namespace" {
  value = kubernetes_namespace_v1.jenkins.metadata[0].name
}

output "release_name" {
  value = helm_release.jenkins.name
}

output "admin_password" {
  value     = random_password.admin.result
  sensitive = true
}

output "url_command" {
  value = "kubectl get svc jenkins -n ${var.namespace}"
}
