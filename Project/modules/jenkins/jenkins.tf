locals {
  oidc = replace(var.oidc_provider_url, "https://", "")
}

resource "kubernetes_namespace_v1" "jenkins" {
  metadata {
    name = var.namespace
  }
}

resource "kubernetes_storage_class_v1" "gp3" {
  metadata {
    name = "ebs-gp3"
  }
  storage_provisioner    = "ebs.csi.aws.com"
  reclaim_policy         = "Delete"
  volume_binding_mode    = "WaitForFirstConsumer"
  allow_volume_expansion = true
  parameters = {
    type = "gp3"
  }
}

# IAM role that allows only the Kaniko agent to push to this ECR repository
resource "aws_iam_role" "kaniko" {
  name = "final-project-jenkins-kaniko"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = var.oidc_provider_arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "${local.oidc}:sub" = "system:serviceaccount:${var.namespace}:jenkins-kaniko"
          "${local.oidc}:aud" = "sts.amazonaws.com"
        }
      }
    }]
  })
}

resource "aws_iam_role_policy" "kaniko" {
  name = "ecr-push"
  role = aws_iam_role.kaniko.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ecr:GetAuthorizationToken"]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage",
        ]
        Resource = var.ecr_repository_arn
      }
    ]
  })
}

resource "kubernetes_service_account_v1" "kaniko" {
  metadata {
    name      = "jenkins-kaniko"
    namespace = kubernetes_namespace_v1.jenkins.metadata[0].name
    annotations = {
      "eks.amazonaws.com/role-arn" = aws_iam_role.kaniko.arn
    }
  }
}

resource "kubernetes_secret_v1" "github" {
  metadata {
    name      = "github-credentials"
    namespace = kubernetes_namespace_v1.jenkins.metadata[0].name
  }
  data = {
    username = var.github_user
    token    = var.github_token
  }
}

resource "random_password" "admin" {
  length  = 20
  special = false
}

resource "helm_release" "jenkins" {
  name       = "jenkins"
  repository = "https://charts.jenkins.io"
  chart      = "jenkins"
  version    = var.chart_version
  namespace  = kubernetes_namespace_v1.jenkins.metadata[0].name
  timeout    = 900

  values = [
    file("${path.module}/values.yaml"),
    yamlencode({
      controller = {
        admin = { password = random_password.admin.result }
        JCasC = {
          configScripts = {
            pipeline = templatefile("${path.module}/casc.yaml.tftpl", {
              region         = var.region
              ecr_repo       = var.ecr_repository_url
              app_repo_url   = var.app_repo_url
              app_branch     = var.app_branch
              chart_repo_url = var.chart_repo_url
            })
          }
        }
      }
    })
  ]

  depends_on = [
    kubernetes_storage_class_v1.gp3,
    kubernetes_secret_v1.github,
    kubernetes_service_account_v1.kaniko,
    aws_iam_role_policy.kaniko,
  ]
}
