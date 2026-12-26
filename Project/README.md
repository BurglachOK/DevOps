# Universal Terraform module for databases

`modules/rds` creates either a single RDS instance or an Aurora cluster, selected by `use_aurora`.
In both cases it also creates a DB subnet group, a security group and a parameter group.

## Important Notice: as im using free plan, i cannot create the Aurora, but im plan it looks like would work with this code.

## Aurora on the AWS Free plan

`use_aurora = true` could not be applied on my Free plan account.

- [Terraform plan](screenshots/aurora-plan.txt): the resources the module would create
- [AWS error](screenshots/aurora-error.txt): the reason it was refused

## Usage

```hcl
module "rds" {
  source = "./modules/rds"

  name       = "lesson-10-db"
  use_aurora = false
  engine     = "postgres"

  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnet_ids
  allowed_cidr_blocks = ["10.0.0.0/16"]
}
```

## Variables

| Name                      | Type           | Default      | Description                                                                  |
| ------------------------- | -------------- | ------------ | ---------------------------------------------------------------------------- |
| `name`                    | `string`       | required     | Name used for the database and all related resources                         |
| `use_aurora`              | `bool`         | `false`      | true creates an Aurora cluster, false creates a single RDS instance          |
| `engine`                  | `string`       | `"postgres"` | Database type: postgres or mysql (the Aurora engine is chosen automatically) |
| `engine_version`          | `string`       | `null`       | Engine version. null uses the AWS default version                            |
| `instance_class`          | `string`       | `null`       | Instance class. null uses db.t4g.micro (RDS) or db.t4g.medium (Aurora)       |
| `multi_az`                | `bool`         | `false`      | RDS: standby in a second zone. Aurora: adds a reader instance                |
| `vpc_id`                  | `string`       | required     | VPC for the database security group                                          |
| `subnet_ids`              | `list(string)` | required     | Subnets for the DB subnet group, in at least two zones                       |
| `allowed_cidr_blocks`     | `list(string)` | `[]`         | CIDR blocks allowed to connect to the database                               |
| `port`                    | `number`       | `null`       | Database port. null uses 5432 (postgres) or 3306 (mysql)                     |
| `db_name`                 | `string`       | `"appdb"`    | Name of the initial database                                                 |
| `username`                | `string`       | `"dbadmin"`  | Master user name                                                             |
| `password`                | `string`       | `null`       | Master password. null lets AWS generate it and store it in Secrets Manager   |
| `parameters`              | `map(string)`  | `{}`         | Extra or overriding DB parameters, as name = value                           |
| `cluster_parameters`      | `map(string)`  | `{}`         | Aurora only: cluster-level parameters, as name = value                       |
| `allocated_storage`       | `number`       | `20`         | RDS only: storage size in GB                                                 |
| `backup_retention_period` | `number`       | `1`          | Days to keep automated backups (Free plan allows at most 1)                  |
| `publicly_accessible`     | `bool`         | `false`      | Whether instances get a public address                                       |
| `skip_final_snapshot`     | `bool`         | `true`       | true deletes the database without a final snapshot                           |
| `deletion_protection`     | `bool`         | `false`      | Blocks deletion of the database                                              |
| `tags`                    | `map(string)`  | `{}`         | Tags added to all resources                                                  |

## How to change the database

| You want                    | Set                                        |
| --------------------------- | ------------------------------------------ |
| Aurora instead of RDS       | `use_aurora = true`                        |
| MySQL instead of PostgreSQL | `engine = "mysql"`                         |
| A specific version          | `engine_version = "16"`                    |
| A bigger instance           | `instance_class = "db.t4g.small"`          |
| High availability           | `multi_az = true`                          |
| Other DB settings           | `parameters = { max_connections = "200" }` |

Changing `use_aurora` or `engine` on an existing database **replaces it and deletes the data**.

Parameter group defaults: `max_connections`, `log_statement` and `work_mem` for PostgreSQL.
MySQL has no `log_statement` or `work_mem`, so it gets `slow_query_log` and `sort_buffer_size`.

## Test only the database

```bash
cd examples/rds
terraform init
terraform apply
terraform destroy
```

To see the Aurora version without creating it: `terraform plan -var use_aurora=true`.

**AWS Free plan:** Aurora is only allowed in "express configuration", outside a VPC, which this module
does not use. So on a Free plan account `use_aurora = true` works with `plan`, but `apply` is refused.

Connections are only allowed from inside the VPC. The password is generated by AWS and stored in Secrets Manager.

---

# CI/CD: CI/CD with Jenkins and Argo CD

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
