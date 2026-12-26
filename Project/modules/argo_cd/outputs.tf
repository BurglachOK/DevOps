output "url_command" {
  value = "kubectl port-forward svc/argocd-server 8081:443 -n ${var.namespace}"
}

output "password_command" {
  value = "kubectl -n ${var.namespace} get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
}
