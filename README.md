# ⚡ DevOps Pulse

### From Git Commit to Production-Oriented AWS Deployment

**End-to-End DevSecOps · Infrastructure as Code · Kubernetes · Automation**

![Release](https://img.shields.io/badge/Release-v1.1.0-22c55e?style=for-the-badge)
![AWS](https://img.shields.io/badge/AWS-EKS-FF9900?style=for-the-badge&logo=amazonwebservices&logoColor=white)
![Jenkins](https://img.shields.io/badge/Jenkins-CI%2FCD-D24939?style=for-the-badge&logo=jenkins&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-IaC-844FBA?style=for-the-badge&logo=terraform&logoColor=white)

![Python](https://img.shields.io/badge/Python-3.12-3776AB?style=flat-square&logo=python&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-2496ED?style=flat-square&logo=docker&logoColor=white)
![Kubernetes](https://img.shields.io/badge/Kubernetes-326CE5?style=flat-square&logo=kubernetes&logoColor=white)
![SonarQube](https://img.shields.io/badge/SonarQube-Quality_Gate-4E9BCD?style=flat-square&logo=sonarqube&logoColor=white)
![Trivy](https://img.shields.io/badge/Trivy-Security-1904DA?style=flat-square&logo=trivy&logoColor=white)
![Helm](https://img.shields.io/badge/Helm-0F1689?style=flat-square&logo=helm&logoColor=white)

---

## 🚀 Project Overview

DevOps Pulse is a hands-on AWS DevSecOps platform built to demonstrate the complete software delivery lifecycle: infrastructure provisioning, automated testing, security enforcement, immutable container releases, controlled Kubernetes deployments and operational validation.

A Python Flask application exposes REST APIs and a responsive operational dashboard that monitors application health, readiness, runtime information and API latency.

## 🏆 Engineering Highlights

| Infrastructure | Delivery | Validation |
| :---: | :---: | :---: |
| **36** Terraform-managed resources | **3** Jenkins pipelines | **5** monitored APIs |
| **2** Availability Zones | **v1.1.0** deployed release | **100%** JS line coverage (local) |
| **2** private EKS worker nodes | **2/2** ready application replicas | **30/30** post-recovery HTTP checks |

## 🏗️ AWS Architecture

```mermaid
flowchart TD
    U[Browser] --> ALB[Public Application Load Balancer]
    G[GitHub] --> J[Jenkins on EC2]
    J --> E[Amazon ECR]
    J --> S[SonarQube]
    J --> T[S3 Terraform state]
    J -->|VPC peering| K[Private EKS API]
    subgraph VPC[Application VPC - two availability zones]
        ALB --> P1[Flask pod - private subnet]
        ALB --> P2[Flask pod - private subnet]
        K --> P1
        K --> P2
    end
    E --> P1
    E --> P2
```

- Dedicated application VPC spanning two Availability Zones, with private EKS worker nodes and a private Kubernetes API endpoint.
- Jenkins on EC2 reaches the cluster through VPC peering; a public ALB routes application traffic directly to pod IPs.
- Terraform remote state uses versioned, encrypted S3 storage with native state locking.
- Separate IAM roles for infrastructure provisioning and application deployment; EKS Pod Identity for the ALB controller.

## 🔄 Automated Delivery Workflows

```mermaid
flowchart LR
    A[GitHub] --> B[Jenkins CI]
    B --> C[Python + JS Tests]
    C --> D[SonarQube Gate]
    D --> E[Trivy + Docker Build]
    E --> F[Container Health Check]
    F --> G[Amazon ECR]
    G --> H[Approved CD]
    H --> I[Private EKS]
    I --> J[Rollout Verification]
```

| Pipeline | Responsibilities |
| --- | --- |
| **Continuous Integration** | Checkout → dependency installation → Python and JS tests → npm audit → SonarQube quality gate → Trivy filesystem scan → Docker build → image scan → container health validation → ECR push |
| **Infrastructure** | Terraform format, init and validate → configuration scan → plan → manual approval → apply |
| **Continuous Deployment** | Manifest validation → security scan → ECR digest resolution → manual approval → server-side dry run → deployment → rollout verification and rollback on rollout failure |

## 🛡️ Security by Design

| Layer | Implemented controls |
| --- | --- |
| Identity | EC2 instance role, temporary STS credentials, scoped deployment role and Kubernetes RBAC |
| Network | Private EKS endpoint, private workers, VPC peering and restricted backend security groups |
| Supply chain | SonarQube quality gate, Trivy vulnerability/misconfiguration/secret scanning, npm audit, dependency lockfiles |
| Containers | Non-root runtime, dropped capabilities, read-only root filesystem, seccomp and disabled privilege escalation |
| Releases | Digest-pinned deployment, manual approvals, startup/readiness/liveness probes and rollback logic |

## 📊 Validation & Reliability

| Test | Observed result |
| --- | --- |
| Final CI build #15 | Successful |
| Kubernetes rollout | 2/2 replicas ready; deployed digest matched ECR |
| JavaScript coverage | 100% lines, 100% functions, 96.81% branches (local V8 report) |
| Public HTTP smoke test | 8/8 checks passed |
| Controlled pod deletion | 59/60 requests succeeded; one transient connection failure |
| Post-recovery validation | 30/30 HTTP 200 responses |

The application recovered automatically after pod deletion. The test demonstrated recovery, not guaranteed zero downtime or a production SLA.

## 🧠 Real Engineering Challenges

| Challenge | Resolution |
| --- | --- |
| EKS node group provisioning failure | Diagnosed IAM service-linked-role permission and instance eligibility failures; corrected permissions and instance type, then reconciled through Terraform |
| SonarQube quality gate failure | Fixed frontend reliability findings and integrated JavaScript LCOV coverage into CI |
| Dependency compatibility and audit issues | Replaced Jest tooling with the native Node.js test runner and a compatible jsdom version |
| Private cluster deployment | Configured VPC peering, temporary IAM role assumption and namespace-scoped RBAC |
| Pod replacement interruption | Verified automatic recovery and identified graceful termination and connection draining as improvement areas |

## 📁 Repository Structure

```text
├── application/          # Flask API, dashboard and Python tests
├── frontend-tests/       # JavaScript unit tests
├── terraform/            # AWS infrastructure and reusable modules
├── kubernetes/           # Deployment, service, ingress, RBAC and PDB
├── helm/                 # ALB controller configuration
├── scripts/              # Bootstrap, deployment, rollback and cleanup
├── Dockerfile
├── Jenkinsfile           # CI
├── Jenkinsfile.infra     # Infrastructure
└── Jenkinsfile.cd        # CD
```

## Getting started

### 1. Run locally (no AWS account required)

Prerequisites: Git, Python 3.12 with pip and venv, and Node.js 22 (at least 22.13.0) with npm for frontend tests. Commands below use Bash on Linux or WSL.

```bash
git clone https://github.com/Nayakharikrishna/project-devops.git
cd project-devops
python3 -m venv .venv
source .venv/bin/activate
pip install -r application/requirements-dev.txt
python application/app.py
```

Open [http://127.0.0.1:5000/dashboard](http://127.0.0.1:5000/dashboard). Stop the server with Ctrl+C.

| Endpoint | Purpose |
| --- | --- |
| `/dashboard` | Operations dashboard |
| `/` | Application metadata |
| `/health` | Health check |
| `/ready` | Readiness check |
| `/info` | Runtime information |
| `/api/v1/status` | Operational status |

### 2. Run tests and security checks

From the repository root:

```bash
PYTHONPATH=application .venv/bin/python -m pytest --cov=application --cov-report=term-missing --cov-report=xml:coverage.xml -v application/tests/
npm ci --engine-strict
npm run test:coverage
npm audit --audit-level=high
```

Python coverage is written to `coverage.xml`; frontend coverage is written to `coverage/lcov.info`. The frontend test command enforces an 80% line-coverage threshold.

### 3. Run with Docker

With Docker installed and running:

```bash
docker build -t devops-pulse:local .
docker run --rm -p 127.0.0.1:8000:8000 devops-pulse:local
```

Open [http://127.0.0.1:8000/dashboard](http://127.0.0.1:8000/dashboard). In a second terminal, run `curl -f http://127.0.0.1:8000/health`. Stop the container with Ctrl+C.

## Deploy to AWS

> **Before deploying:** This repository contains configuration specific to the original AWS lab. Local execution requires no AWS changes, but cloud deployment is not plug-and-play. Use your own AWS account, review IAM permissions and costs, and never apply the original account settings unchanged.

### 4. Prepare the cloud environment

- Provision a Linux EC2 Jenkins host with an instance role, private IP and sufficient memory for Jenkins, Docker and SonarQube. Install Git, Java 21, Jenkins, Python with venv, Node.js 22/npm, Docker, AWS CLI v2, Terraform, Trivy, kubectl, Helm and kubeconform. Ensure the Jenkins service user can execute these tools and access Docker. Docker group access is effectively root-equivalent.
- Create an ECR repository named `devops-pulse` and a unique S3 state bucket with versioning, encryption and public access blocked. The S3 backend uses native lockfiles; grant the host access to the state and lock objects.
- Create `DevOpsPulseTerraformRole` and `DevOpsPulseCDRole`, trusted by the Jenkins host role. The provisioning role needs scoped VPC, EKS, IAM, Pod Identity and load-balancer discovery permissions; the CD role needs `eks:DescribeCluster` and the Kubernetes access entry/RBAC defined in this project. The host needs ECR push/read, state access and permission to assume the roles. Exact bootstrap IAM policies are not all included in this repository; configure and review them before provisioning.
- Use a region supporting the configured EKS version and worker instance type. The original lab used `us-east-1`, EKS 1.36 and `m7i-flex.large` workers. Confirm quotas, availability and charges in your account.

### 5. Adapt the account-specific configuration

Find the original values before making changes:

```bash
git grep -nE '447267488472|vpc-0f10aee535b0f31f1|rtb-065d38878e1422029|172\.31\.21\.134|us-east-1'
```

| Files | Values to review or replace |
| --- | --- |
| `terraform/envs/dev/backend.tf` | Your state bucket and region |
| `terraform/envs/dev/main.tf` | Provisioning role ARN, region, AZs, Jenkins VPC, route table and private IP/CIDR |
| `terraform/modules/eks/access.tf` | Your CD role ARN |
| `Jenkinsfile`, `Jenkinsfile.cd` | Account ID, ECR registry/repository, CD role and region |
| `kubernetes/deployment.yaml` | Your ECR image registry |
| `scripts/{bootstrap-cluster,install-alb-controller,deploy-ingress,cleanup-cluster}.sh` | Provisioning role ARN and region |
| `Jenkinsfile.infra`, Helm values, Terraform modules | Region, cluster name, versions and network settings if changed |

Keep the Jenkins and application VPC CIDRs non-overlapping. Verify the route table actually serves the Jenkins subnet. Do not commit credentials, private keys, Terraform state or plans.

### 6. Configure Jenkins

Install Pipeline, Git and SonarQube Scanner plugins (and their required dependencies). Configure the SonarQube server under Jenkins system settings as `SonarQube`, with a secret-text token, and configure the scanner tool as `SonarScanner`. Create the SonarQube project `DevOps-Pulse`, configure the quality gate and add a webhook to your reachable Jenkins URL ending in `/sonarqube-webhook/`. Restrict access to Jenkins and SonarQube.

Create three Pipeline jobs using **Pipeline script from SCM**, Git, your repository URL and branch `*/main` (or your chosen branch):

| Job | Script path | Execution |
| --- | --- | --- |
| `devops-pulse-ci` | `Jenkinsfile` | Build and publish an image; record its numeric build tag |
| `devops-pulse-infra` | `Jenkinsfile.infra` | First `RUN_PLAN=true`; review plan, then `DEPLOY_INFRA=true` and approve |
| `devops-pulse-cd` | `Jenkinsfile.cd` | After bootstrap, set `IMAGE_TAG` to a successful CI build number and `DEPLOY_APP=true`; approve |

### 7. Provision and deploy

Run the infrastructure job after the account configuration is committed. From the configured Jenkins EC2 host, with the same repository revision and AWS identity, initialize the backend and bootstrap the cluster:

```bash
terraform -chdir=terraform/envs/dev init -lockfile=readonly
terraform -chdir=terraform/envs/dev output
bash scripts/install-alb-controller.sh
bash scripts/bootstrap-cluster.sh
bash scripts/deploy-ingress.sh
```

Run the CI and CD jobs as described above. Obtain the ALB hostname from the ingress output (the ALB can take time to become ready). Check `http://<ALB-hostname>/health` and open `http://<ALB-hostname>/dashboard`. Verify two ready replicas and healthy ALB targets before testing resilience. The bootstrap scripts use temporary kubeconfig files and the provisioning role; they do not configure a permanent kubectl context.

### 8. Troubleshooting and cleanup

If CI fails, inspect the failing stage before retrying. For EKS provisioning errors, check node group health, IAM permissions and EC2 launch eligibility; reconcile with Terraform rather than deleting state entries. If the ALB is not ready, check controller logs, ingress events, target health and security groups. A failed CD rollout invokes the repository rollback script when a previous revision exists.

AWS resources incur charges. To remove this lab, first back up the source and state securely. From the configured host, run:

```bash
bash scripts/cleanup-cluster.sh
terraform -chdir=terraform/envs/dev plan -destroy -out=destroy.tfplan
terraform -chdir=terraform/envs/dev apply destroy.tfplan
```

The cleanup script prompts for `DELETE`, removes ingress and waits for ALB resources before uninstalling the controller. Review the destroy plan before applying. Keep the state bucket and IAM roles until Terraform finishes. Separately remove project-owned ECR images/repository, state bucket versions, bootstrap IAM resources and Jenkins EC2 resources when no longer needed. Verify no project-owned billable resources remain; do not delete shared infrastructure.

## 🎯 Production Readiness Roadmap

The project was implemented and validated in a real AWS lab. Further production hardening includes HTTPS with ACM, centralized observability, HPA after dependency remediation, multi-AZ NAT, stronger workload placement guarantees and graceful connection draining. Infrastructure cleanup was planned after final documentation.

---

## 🖥️ Live Application Dashboard

Actual screenshots captured from the deployed **DevOps Pulse v1.1.0** application on Amazon EKS on December 10, 2026.

### Operations Overview

Application health, readiness, latency history and runtime information.


<!-- Maintainer: upload the original screenshot at this path, or replace the link with a GitHub-hosted attachment URL. -->

### API Endpoint Monitor

Live status and response latency for all five API endpoints, with browser-session success metrics and automatic refresh.


<!-- Maintainer: upload the original screenshot at this path, or replace the link with a GitHub-hosted attachment URL. -->
---

## 🖥️ Application Dashboard

The DevOps Pulse dashboard provides real-time
application health, readiness, API latency,
runtime information and endpoint monitoring.

### Operations Overview<img width="1873" height="897" alt="dashboard-api-monitor" src="https://github.com/user-attachments/assets/f705be11-e713-4bd1-8cae-93be55753ed9" />
<img width="1887" height="898" alt="dashboard-overview" src="https://github.com/user-attachments/assets/03037ef5-bd01-4219-a61f-ad132abde7b6" />

