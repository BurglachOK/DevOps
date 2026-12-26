output "admin_password" {
  description = "Grafana password for user admin"
  value       = random_password.admin.result
  sensitive   = true
}

output "url_command" {
  description = "Opens Grafana on localhost:3000"
  value       = "kubectl port-forward svc/grafana 3000:80 -n ${var.namespace}"
}
