resource "random_password" "admin" {
  length  = 20
  special = false
}

# Prometheus, Grafana, Alertmanager and ready-made Kubernetes dashboards
resource "helm_release" "monitoring" {
  name             = "monitoring"
  repository       = "https://prometheus-community.github.io/helm-charts"
  chart            = "kube-prometheus-stack"
  version          = var.chart_version
  namespace        = var.namespace
  create_namespace = true
  timeout          = 900

  values = [
    file("${path.module}/values.yaml"),
    yamlencode({ grafana = { adminPassword = random_password.admin.result } }),
  ]
}
