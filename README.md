# Production-Grade Linkwarden Deployment on ECS Fargate

A production-style deployment of **Linkwarden**, a self-hosted bookmark and link management application, running on **AWS ECS Fargate**. The project uses **Terraform** for modular infrastructure-as-code, **Docker** for containerisation, **Amazon ECR** for image storage, and **GitHub Actions** for CI/CD.

The application is secured with **HTTPS** through AWS Certificate Manager (ACM) and exposed through the custom domain **`linkwarden.ecsv1.online`**, with DNS hosted on **Route 53**.

---


## Live Application

**Live Domain:** [linkwarden.ecsv1.online](https://linkwarden.ecsv1.online/)  **⚠️ Note:** Hosted for showcase purposes. May be temporarily unavailable.

![Linkwarden Live Showcase](assets/showcaselive-ezgif.com-video-to-gif-converter%20(1).gif)

## Architecture Overview

![Linkwarden AWS Architecture Diagram](assets/ecs_linkwarden-arc.jpeg)


### Key Decisions

* **ECS Fargate** removes the need to manage underlying servers.
* **ECR** stores the container image used by ECS.
* **ALB** provides the public entry point and routes application traffic.
* **ACM** provides HTTPS for `linkwarden.ecsv1.online`.
* **Route 53** hosts the DNS zone and application record.
* **Amazon RDS PostgreSQL** provides persistent relational database storage.
* **Meilisearch** provides search functionality for Linkwarden.
* **Terraform** manages the infrastructure through reusable modules.
* **S3** provides remote Terraform state with native S3 locking.
* **GitHub OIDC** allows GitHub Actions to authenticate with AWS without storing long-lived AWS credentials.

---

## Repository Structure

```text
ecs-linkwarden/
│
├── .github/
│   └── workflows/
│       ├── build.yml
│       └── deploy.yml
│
├── app/
│   └── linkwarden/
│
├── assets/
│
├── bootstrap/
│
├── infra/
│   ├── modules/
│   │   ├── vpc/
│   │   ├── ecr/
│   │   ├── ecs/
│   │   ├── iam/
│   │   ├── alb/
│   │   ├── acm/
│   │   └── route53/
│   │
│   ├── backend.tf
│   ├── main.tf
│   ├── outputs.tf
│   ├── provider.tf
│   └── variables.tf
│
├── Dockerfile
├── .dockerignore
├── .gitignore
├── trust-policy.json
└── README.md
```

---

## Infrastructure Components

### Networking

* **AWS VPC** and subnet networking
* **Route tables** and associations
* **Network ACLs**
* Security groups controlling communication between infrastructure components

### Compute & Containers

* **ECS Fargate**
* **Amazon ECR**
* Containerised **Linkwarden** application
* **Meilisearch** supporting service
* ECS task definitions and services

### Database & Storage

* **Amazon RDS PostgreSQL**
* AWS Secrets Manager for application secrets
* Persistent database storage

### Load Balancing & TLS

* **Application Load Balancer**
* **AWS Certificate Manager**
* HTTPS for `linkwarden.ecsv1.online`

### DNS & State

* **Route 53** for DNS
* **Porkbun** for domain registration
* **S3** remote Terraform state
* Native **S3 state locking**

---

## CI/CD Pipeline

### Build - `build.yml`

* Authenticates to AWS using **GitHub OIDC**.
* Builds the Linkwarden Docker image using Docker Buildx.
* Authenticates with **Amazon ECR**.
* Pushes the container image to the `ecs-linkwarden` ECR repository.
* Uses the `bootstrap` image tag for the current deployment workflow.

### Deploy - `deploy.yml`

* Triggered after successful completion of the image build workflow.
* Authenticates to AWS using **GitHub OIDC**.
* Updates the ECS service to deploy the latest image.
* Sets the desired ECS service count to one.
* Forces a new ECS deployment.
* Waits for the ECS service to reach a stable state.

---

## Tech Stack

### Cloud & Infrastructure

* **AWS**
* **Terraform**
* **ECS Fargate**
* **ECR**
* **VPC**
* **ALB**
* **ACM**
* **Route 53**
* **Amazon RDS PostgreSQL**
* **AWS Secrets Manager**
* **Amazon S3**

### CI/CD

* **GitHub Actions**
* **GitHub OIDC**
* **Docker Buildx**

### Application

* **Linkwarden**
* **PostgreSQL**
* **Meilisearch**
* **Docker**

---

## Terraform Design

The infrastructure follows a **modular Terraform architecture**:

* `vpc` - networking and subnet infrastructure
* `ecr` - container image registry
* `ecs` - application workloads and Fargate services
* `iam` - IAM roles, policies and GitHub OIDC authentication
* `alb` - application load balancing
* `acm` - TLS certificates
* `route53` - DNS management

The root **`main.tf`** acts as the orchestration layer, while resources remain inside their respective modules.

The project also uses a separate **bootstrap** configuration to provision the S3 remote Terraform state backend before deploying the main infrastructure.

---

## Debugging Highlight

### GitHub OIDC Trust Policy

GitHub Actions initially failed to assume the AWS deployment role because the repository identity in the OIDC token did not match the IAM role's trust policy.

The CloudTrail event revealed the actual repository subject. The IAM trust policy was updated to match the exact repository identity and `main` branch.

### Amazon ECR Image Push Permissions

The Docker image build initially failed during the ECR push because the GitHub Actions IAM role was missing required ECR permissions.

The policy was updated to include `ecr:BatchGetImage` and `ecr:GetDownloadUrlForLayer`, alongside the existing image upload permissions.

After applying the IAM changes through Terraform, the image was successfully pushed to ECR and the ECS deployment completed successfully.

---

## Key Learnings

* GitHub OIDC provides secure AWS authentication without requiring long-lived access keys.
* IAM trust policies must match the identity presented in GitHub's OIDC token.
* ECR image push operations require the correct repository-level permissions.
* Terraform modules help organise and maintain reusable infrastructure.
* Remote Terraform state and native S3 locking support safer infrastructure management.
* ECS service stability does not automatically guarantee application-level functionality.
* Separating image building from deployment creates a clearer CI/CD workflow.
* AWS Secrets Manager provides a secure way to manage application secrets.
* Persistent database storage is essential for stateful applications such as Linkwarden.

---

## 👤 Author

### **Yacin Djama**

![DevOps Engineer](https://img.shields.io/badge/-DevOps%20Engineer-red)

🔗 [LinkedIn](https://linkedin.com/in/yacindjama) &nbsp;|&nbsp; 💻 [GitHub](https://github.com/YacinD) &nbsp;|&nbsp; ✉️ [Email](mailto:Yacin.Djama@hotmail.com)

---