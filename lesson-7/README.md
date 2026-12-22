# Lesson 7: Django on EKS with Helm

Terraform creates the VPC, ECR, the EKS cluster, plus S3 and DynamoDB for the state.
The Helm chart runs Django with PostgreSQL.

- `modules/` - Terraform modules
- `charts/django-app/` - Helm chart (Deployment, Service, ConfigMap, HPA, Postgres)
- `app/` - Django app and Dockerfile

## How to run

Commands are for Git Bash, from the `lesson-7` folder.

**1. Infrastructure**

On the first run the bucket doesn't exist yet, so turn the backend off for a moment:

```bash
mv backend.tf backend.tf.off
terraform init
terraform apply
mv backend.tf.off backend.tf
terraform init -migrate-state
```

**2. Push the image to ECR**

```bash
REPO=$(terraform output -raw ecr_repository_url)
aws ecr get-login-password --region eu-north-1 | docker login --username AWS --password-stdin ${REPO%/*}
docker build --platform linux/amd64 -t $REPO:v2 ./app
docker push $REPO:v2
```

**3. Deploy**

```bash
aws eks update-kubeconfig --region eu-north-1 --name lesson-7-eks
helm upgrade --install django ./charts/django-app --set image.repository=$REPO
```

**4. Check**

```bash
kubectl get pods,svc,hpa,configmap
```

Open the `EXTERNAL-IP` address in a browser (HTTP).

## Notes

- Environment variables are in `values.yaml` and reach the pods through a ConfigMap. The passwords are test ones.
- HPA keeps 2 to 6 pods, scaling above 70% CPU.
- Nodes are `t3.small` because the account is on the Free plan.

## Clean up

```bash
helm uninstall django
# wait a few minutes for the load balancer to be removed
mv backend.tf backend.tf.off
terraform init -migrate-state
terraform destroy
mv backend.tf.off backend.tf
```

## Screenshots

![Running pods and services](screenshots/screen1.png)
