# Database settings for the application, so no password is stored in Git
resource "random_password" "db" {
  length  = 24
  special = false
}

resource "random_password" "django" {
  length  = 50
  special = false
}

resource "kubernetes_namespace_v1" "django" {
  metadata {
    name = "django"
  }
  depends_on = [module.eks]
}

resource "kubernetes_secret_v1" "django" {
  metadata {
    name      = "django-secrets"
    namespace = kubernetes_namespace_v1.django.metadata[0].name
  }
  data = {
    POSTGRES_HOST     = module.rds.endpoint
    POSTGRES_PORT     = tostring(module.rds.port)
    POSTGRES_DB       = module.rds.db_name
    POSTGRES_USER     = "dbadmin"
    POSTGRES_PASSWORD = random_password.db.result
    DJANGO_SECRET_KEY = random_password.django.result
  }
}
