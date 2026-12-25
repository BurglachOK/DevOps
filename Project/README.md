# Lesson 8-9: CI/CD with Jenkins and Argo CD

Push code, and it gets to the cluster by itself. Jenkins builds the Django image with Kaniko,
pushes it to ECR and writes the new tag into the chart repo. Argo CD sees the commit and updates EKS.

```mermaid
flowchart LR
  dev[git push] --> jenkins[Jenkins]
  jenkins -- Kaniko --> ecr[(Amazon ECR)]
  jenkins -- new tag --> chart[Chart repo, main]
  chart --> argo[Argo CD]
  argo --> eks[EKS]
  ecr --> eks
```

- `modules/` - Terraform: VPC, ECR, EKS, S3 backend, Jenkins, Argo CD
- `app/` - Django app and Dockerfile
- `Jenkinsfile` - the pipeline
- `charts/django-app/` - copy of the chart
- Chart repo watched by Argo CD: https://github.com/BurglachOK/ArgoCDhw8-9

## Apply Terraform

Git Bash, from the `Project` folder. You need a GitHub token with **Contents: read and write** on both repos.

```bash
read -rs TF_VAR_github_token && export TF_VAR_github_token

# first run only: the state bucket doesn't exist yet
mv backend.tf backend.tf.off
terraform init
terraform apply
mv backend.tf.off backend.tf
terraform init -migrate-state

aws eks update-kubeconfig --region eu-north-1 --name lesson-8-9-eks
```

## Check the Jenkins job

```bash
kubectl get svc jenkins -n jenkins
terraform output -raw jenkins_admin_password
```

Open `http://EXTERNAL-IP:8080`, log in as `admin`, open `django-cicd` and click **Build Now**.
After the first run, Jenkins checks Git every 2 minutes and builds new commits by itself.

## See the result in Argo CD

```bash
kubectl get svc argocd-server -n argocd
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d
```

Open `https://EXTERNAL-IP` (the certificate is self-signed) and log in as `admin`.
The `django` app should be **Synced** and **Healthy**.

```bash
kubectl get pods,svc,hpa -n django
```

## Screenshots

Jenkins pipeline:

![Jenkins](screenshots/jenkins.png)

Commits by Jenkins:

![Chart repo commits](screenshots/2nd_repo.png)

Argo CD:

![Argo CD](screenshots/argo.png)

The app before a code change:

![Django before](screenshots/django.png)

After `git push`, built and deployed automatically:

![Django after](screenshots/django_after_jenkins.png)

## Destroy

```bash
kubectl delete application django -n argocd
mv backend.tf backend.tf.off
terraform init -migrate-state
terraform destroy
mv backend.tf.off backend.tf
```

## Notes

- Nodes are `m7i-flex.large`, because Jenkins and Argo CD need the memory.
- Passwords in `values.yaml` are test values. Database data is lost if its pod restarts.
- The GitHub token ends up in the Terraform state, so state files are never committed.
