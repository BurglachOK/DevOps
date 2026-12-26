# 🚀 Final project: DevOps platform on AWS

**`git push` and the app deploys itself.** Terraform builds the whole platform: network, cluster, database, CI/CD and monitoring.

![Terraform](https://img.shields.io/badge/Terraform-7B42BC?logo=terraform&logoColor=white)
![Kubernetes](https://img.shields.io/badge/Amazon_EKS-326CE5?logo=kubernetes&logoColor=white)
![Jenkins](https://img.shields.io/badge/Jenkins-D24939?logo=jenkins&logoColor=white)
![Argo CD](https://img.shields.io/badge/Argo_CD-EF7B4D?logo=argo&logoColor=white)
![Grafana](https://img.shields.io/badge/Grafana-F46800?logo=grafana&logoColor=white)

```mermaid
flowchart LR
  dev[git push] --> jenkins[Jenkins]
  jenkins -- Kaniko --> ecr[(ECR)]
  jenkins -- new tag --> chart[Chart repo]
  chart --> argo[Argo CD]
  argo --> app[Django on EKS]
  ecr --> app
  app --> rds[(RDS PostgreSQL)]
  prom[Prometheus] --> app
  grafana[Grafana] --> prom
```

**Contents:** [Results](#-results) · [Structure](#-structure) · [Security](#-security) · [Deploy](#%EF%B8%8F-deploy) · [Tools](#-open-the-tools) · [Autoscaling](#-autoscaling) · [Destroy](#-destroy)

## 📸 Results

### CI/CD

Jenkins builds the image:

![Jenkins](screenshots/jenkins.png)

Jenkins commits into the chart repo:

![Chart repo](screenshots/2nd_repo_with_commits.png)

Argo CD syncs it to the cluster:

![Argo CD](screenshots/argo.png)

The deployed application, connected to RDS:

![Django](screenshots/django.png)

### Monitoring and autoscaling

Grafana during the load test:

![Grafana](screenshots/grafana.png)

The HPA scaled from 2 to 6 pods:

![HPA](screenshots/hpa.png)

## 📁 Structure

| Path                   | Content                                                                                       |
| ---------------------- | --------------------------------------------------------------------------------------------- |
| `modules/`           | `s3-backend`, `vpc`, `ecr`, `eks`, `rds`, `jenkins`, `argo_cd`, `monitoring`  |
| `Django/`            | Application, Dockerfile, Jenkinsfile, docker-compose.yaml                                     |
| `charts/django-app/` | Copy of the chart. Argo CD watches the [chart repo](https://github.com/BurglachOK/ArgoCDhw8-9) |
| `examples/rds/`      | Using the database module on its own                                                          |
| `app_secrets.tf`     | Database settings for the application                                                         |

## 🔒 Security

- EKS nodes and the database are in private subnets.
- The database accepts connections only from the private subnets.
- Jenkins, Argo CD and Grafana are not public; they are opened with `port-forward`.
- Jenkins pushes to ECR with an IAM role limited to one repository (IRSA).
- Terraform generates the database password and Django key and puts them in a Kubernetes Secret, not in Git.
- The application is public over HTTP, as there is no domain for TLS.

> [!WARNING]
> The Terraform state contains the passwords and the GitHub token. Never commit or share state files.

## ⚙️ Deploy

Git Bash, from the `Project` folder. You need a GitHub token with **Contents: read and write** on both repos.
Jenkins builds the branch set in `app_branch` (`final_project`).

```bash
export TF_VAR_github_token=...   # do not save it in Git

# first run only: the state bucket does not exist yet
mv backend.tf backend.tf.off
terraform init
terraform apply
mv backend.tf.off backend.tf
terraform init -migrate-state

aws eks update-kubeconfig --region eu-north-1 --name final-project-eks
kubectl get all -n jenkins
kubectl get all -n argocd
kubectl get all -n monitoring
```

## 🧰 Open the tools

Run each `port-forward` in its own terminal.

| Tool    | Command                                                       | Address                |
| ------- | ------------------------------------------------------------- | ---------------------- |
| Jenkins | `kubectl port-forward svc/jenkins 8080:8080 -n jenkins`     | http://localhost:8080  |
| Argo CD | `kubectl port-forward svc/argocd-server 8081:443 -n argocd` | https://localhost:8081 |
| Grafana | `kubectl port-forward svc/grafana 3000:80 -n monitoring`    | http://localhost:3000  |

The user name is `admin` everywhere. Passwords:

```bash
terraform output -raw jenkins_admin_password
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d
terraform output -raw grafana_admin_password
```

In Jenkins, run `django-cicd` once with **Build Now**. Later commits are picked up every 2 minutes.

```bash
kubectl get pods,svc,hpa -n django   # the app address is EXTERNAL-IP of service/django
```

## 📈 Autoscaling

The HPA keeps 2 to 6 pods and scales above 70% CPU. To see it work:

```bash
for i in 1 2 3; do kubectl run load$i -n django --image=busybox:1.36 --restart=Never -- sh -c "while true; do wget -q -O- http://django; done"; done
kubectl get hpa django -n django -w

# stop the load
kubectl delete pod -n django load1 load2 load3
```

In Grafana open **Dashboards → Kubernetes / Compute Resources / Namespace (Pods)** and choose `django`.

## 🧹 Destroy

```bash
kubectl delete application django -n argocd
mv backend.tf backend.tf.off
terraform init -migrate-state
terraform destroy
mv backend.tf.off backend.tf
```

The state bucket is destroyed too, so the next run starts with the "first run" steps.
