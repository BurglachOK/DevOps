resource "helm_release" "argo_cd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.chart_version
  namespace        = var.namespace
  create_namespace = true
  timeout          = 900

  values = [file("${path.module}/values.yaml")]
}

# Creates the Argo CD Application and repository entry
resource "helm_release" "apps" {
  name      = "argocd-apps"
  chart     = "${path.module}/charts"
  namespace = var.namespace

  values = [yamlencode({
    applications = [{
      name      = "django"
      repoURL   = var.chart_repo_url
      path      = "django-app"
      revision  = "main"
      namespace = var.app_namespace
    }]
    repositories = [{
      name = "django-chart"
      url  = var.chart_repo_url
    }]
  })]

  depends_on = [helm_release.argo_cd]
}
