# Universal Terraform module for databases

**One module, two kinds of database.** Flip `use_aurora` to choose between a single RDS instance and an Aurora cluster.

![Terraform](https://img.shields.io/badge/Terraform-%E2%89%A51.5-7B42BC?logo=terraform&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-supported-4169E1?logo=postgresql&logoColor=white)
![MySQL](https://img.shields.io/badge/MySQL-supported-4479A1?logo=mysql&logoColor=white)

```mermaid
flowchart LR
  flag{use_aurora?}
  flag -- false --> rds[(RDS instance)]
  flag -- true --> aurora[(Aurora cluster + writer)]
  shared[Subnet group<br/>Security group<br/>Parameter group] --- rds
  shared --- aurora
```

**Contents:** [Aurora and the Free plan](#-aurora-and-the-free-plan) · [Quick start](#-quick-start) · [Usage](#-usage) · [Variables](#%EF%B8%8F-variables) · [Changing the database](#-changing-the-database) · [CI/CD](#-cicd-pipeline)

## ⚠️ Aurora and the Free plan

> [!IMPORTANT]
> My account is on the AWS Free plan, which only allows Aurora in "express configuration", outside a VPC.
> So `use_aurora = true` could not be applied here. The plan shows what the module would create.

| Proof | What it shows |
| --- | --- |
| [Terraform plan](screenshots/aurora-plan.txt) | The Aurora resources the module would create |
| [AWS error](screenshots/aurora-error.txt) | Why AWS refused them |

## 🚀 Quick start

Test only the database, without EKS or Jenkins:

```bash
cd examples/rds
terraform init
terraform apply                        # RDS
terraform plan -var use_aurora=true    # preview Aurora
terraform destroy
```

## 📦 Usage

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

> [!NOTE]
> The database accepts connections only from the allowed CIDR blocks and has no public address by default.
> AWS generates the password and keeps it in Secrets Manager.

## ⚙️ Variables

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

## 🔧 Changing the database

| You want                    | Set                                        |
| --------------------------- | ------------------------------------------ |
| Aurora instead of RDS       | `use_aurora = true`                        |
| MySQL instead of PostgreSQL | `engine = "mysql"`                         |
| A specific version          | `engine_version = "16"`                    |
| A bigger instance           | `instance_class = "db.t4g.small"`          |
| High availability           | `multi_az = true`                          |
| Other DB settings           | `parameters = { max_connections = "200" }` |

> [!WARNING]
> Changing `use_aurora` or `engine` on an existing database **replaces it and deletes the data**.

**Parameter group defaults:** PostgreSQL gets `max_connections`, `log_statement` and `work_mem`.
MySQL has no `log_statement` or `work_mem`, so it gets `slow_query_log` and `sort_buffer_size` instead.

## 🔁 CI/CD pipeline

The project also contains the Jenkins + Argo CD pipeline from lesson 8-9.

<details>
<summary><b>Show the CI/CD guide and screenshots</b></summary>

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

### Apply Terraform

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

### Check the Jenkins job

```bash
kubectl get svc jenkins -n jenkins
terraform output -raw jenkins_admin_password
```

Open `http://EXTERNAL-IP:8080`, log in as `admin`, open `django-cicd` and click **Build Now**.
After the first run, Jenkins checks Git every 2 minutes and builds new commits by itself.

### See the result in Argo CD

```bash
kubectl get svc argocd-server -n argocd
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d
```

Open `https://EXTERNAL-IP` (the certificate is self-signed) and log in as `admin`.
The `django` app should be **Synced** and **Healthy**.

```bash
kubectl get pods,svc,hpa -n django
```

### Screenshots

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

### Destroy

```bash
kubectl delete application django -n argocd
mv backend.tf backend.tf.off
terraform init -migrate-state
terraform destroy
mv backend.tf.off backend.tf
```

### Notes

- Nodes are `m7i-flex.large`, because Jenkins and Argo CD need the memory.
- Passwords in `values.yaml` are test values. Database data is lost if its pod restarts.
- The GitHub token ends up in the Terraform state, so state files are never committed.

</details>
