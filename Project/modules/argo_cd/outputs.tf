output "url_command" {
  value = "kubectl get svc argocd-server -n ${var.namespace}"
}

output "password_command" {
  value = "kubectl -n ${var.namespace} get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
}
