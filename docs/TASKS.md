# 🚀 SRE Learning Lab - Complete Tasks Guide

## Overview

This repository contains a microservices application (API Gateway + User Service + Frontend). Your task is to take this code and deploy it end-to-end in a production-ready manner.

**Application Architecture:**
```
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│  Frontend   │────▶│ API Gateway │────▶│ User Service│
│  (React)    │     │    (Go)     │     │  (Python)   │
└─────────────┘     └─────────────┘     └─────────────┘
                           │                    │
                           ▼                    ▼
                    ┌─────────────┐     ┌─────────────┐
                    │   Redis     │     │  PostgreSQL │
                    └─────────────┘     └─────────────┘
```

---

## Phase 1: Containerization 📦

### Task 1.1: Create Dockerfiles
**Objective:** Create production-ready Dockerfiles for each service.

#### For `apps/api-gateway/Dockerfile`:
- [ ] Use multi-stage build (builder + runtime)
- [ ] Use `golang:1.21-alpine` as builder
- [ ] Use `gcr.io/distroless/static-debian12` or `alpine` for runtime
- [ ] Build the Go binary with `-ldflags="-w -s"` for smaller binary
- [ ] Run as non-root user
- [ ] Set proper ENTRYPOINT

#### For `apps/user-service/Dockerfile`:
- [ ] Use multi-stage build
- [ ] Use `python:3.11-slim` as base
- [ ] Create a virtual environment in the image
- [ ] Install dependencies from `requirements.txt`
- [ ] Run as non-root user (uid 1000)
- [ ] Set proper health check

#### For `apps/frontend/Dockerfile`:
- [ ] Similar to user-service
- [ ] Environment variable for API_GATEWAY_URL

### Task 1.2: Create docker-compose.yml
**Objective:** Create local development environment with all services.

Create `docker-compose.yml` at root:
- [ ] Define all 5 services (frontend, api-gateway, user-service, postgres, redis)
- [ ] Set up proper networking
- [ ] Configure environment variables
- [ ] Set up volume for PostgreSQL persistence
- [ ] Configure health checks
- [ ] Ensure services start in correct order (depends_on)

**Test:** Run `docker-compose up` and verify all services are healthy.

---

## Phase 2: Infrastructure as Code 🏗️

### Task 2.1: Create Terraform Structure
```
terraform/
├── modules/
│   ├── vpc/
│   ├── eks/
│   ├── rds/
│   ├── elasticache/
│   └── observability/
├── environments/
│   ├── dev/
│   └── prod/
└── main.tf
```

### Task 2.2: Create VPC Module
**File:** `terraform/modules/vpc/main.tf`

- [ ] Create VPC with CIDR 10.0.0.0/16
- [ ] Create 3 public subnets (for ALB, NAT Gateway)
- [ ] Create 3 private subnets (for EKS nodes, RDS)
- [ ] Create Internet Gateway
- [ ] Create NAT Gateway (in public subnet)
- [ ] Create route tables
- [ ] Enable VPC Flow Logs
- [ ] Tag subnets for Kubernetes (kubernetes.io/cluster/<name>: shared)

### Task 2.3: Create EKS Module
**File:** `terraform/modules/eks/main.tf`

- [ ] Create EKS cluster (version 1.28+)
- [ ] Create managed node groups:
  - [ ] System node group (for core services)
  - [ ] Application node group (for workloads)
- [ ] Create IAM roles for:
  - [ ] Cluster role
  - [ ] Node role
  - [ ] Service account roles (IRSA)
- [ ] Enable cluster encryption
- [ ] Configure logging (audit, api, authenticator)
- [ ] Create aws-auth ConfigMap for node access

### Task 2.4: Create RDS Module
**File:** `terraform/modules/rds/main.tf`

- [ ] Create RDS subnet group
- [ ] Create PostgreSQL instance (RDS)
- [ ] Configure:
  - [ ] Multi-AZ for production
  - [ ] Automated backups (7-day retention)
  - [ ] Encryption at rest
  - [ ] Security group (port 5432 from EKS only)
- [ ] Create database credentials in AWS Secrets Manager

### Task 2.5: Create ElastiCache Module (Redis)
**File:** `terraform/modules/elasticache/main.tf`

- [ ] Create subnet group
- [ ] Create Redis replication group
- [ ] Configure:
  - [ ] Multi-AZ enabled
  - [ ] Encryption in-transit
  - [ ] Encryption at-rest
  - [ ] Security group (port 6379 from EKS only)

### Task 2.6: Create Environment Files
**File:** `terraform/environments/dev/terraform.tfvars`

- [ ] Define environment-specific variables
- [ ] Configure smaller instance sizes for dev
- [ ] Configure production variables in `prod/`

### Task 2.7: Create Outputs
**File:** `terraform/outputs.tf`

Output the following for Kubernetes configuration:
- [ ] EKS cluster endpoint
- [ ] EKS cluster certificate authority
- [ ] RDS endpoint
- [ ] Redis endpoint
- [ ] VPC ID
- [ ] Private subnet IDs

---

## Phase 3: Kubernetes Configuration ⛵

### Task 3.1: Create Namespace Structure
```yaml
# k8s/base/namespace.yaml
```
- [ ] Create `production` namespace
- [ ] Add labels for monitoring

### Task 3.2: Create ConfigMaps
**File:** `k8s/base/configmaps.yaml`

- [ ] Create ConfigMap for user-service:
  ```yaml
  data:
    DATABASE_HOST: "<from terraform output>"
    REDIS_HOST: "<from terraform output>"
    ENVIRONMENT: "production"
  ```

### Task 3.3: Create Secrets
**File:** Create `k8s/base/secrets.yaml` (DO NOT commit real values)

- [ ] Create Secret for database credentials
- [ ] Create Secret for redis password
- [ ] Use `stringData` for easy creation, then switch to `data` with base64

**Note:** In production, use External Secrets Operator or Sealed Secrets

### Task 3.4: Create Deployments

#### API Gateway Deployment
**File:** `k8s/base/api-gateway-deployment.yaml`

- [ ] Create Deployment with:
  - [ ] 3 replicas
  - [ ] Resource requests (100m CPU, 128Mi memory)
  - [ ] Resource limits (500m CPU, 512Mi memory)
  - [ ] Liveness probe on `/health`
  - [ ] Readiness probe on `/ready`
  - [ ] Environment variables for USER_SERVICE_URL
  - [ ] Graceful shutdown (terminationGracePeriodSeconds: 30)
  - [ ] Security context (runAsNonRoot: true)

#### User Service Deployment
**File:** `k8s/base/user-service-deployment.yaml`

- [ ] Create Deployment with:
  - [ ] 2 replicas
  - [ ] Resource requests/limits
  - [ ] Liveness & readiness probes
  - [ ] ConfigMap and Secret references
  - [ ] Init container for DB migration check

#### Frontend Deployment
**File:** `k8s/base/frontend-deployment.yaml`

- [ ] Create Deployment with proper configuration

### Task 3.5: Create Services
**File:** `k8s/base/services.yaml`

- [ ] Create ClusterIP service for api-gateway (port 8080)
- [ ] Create ClusterIP service for user-service (port 8000)
- [ ] Create ClusterIP service for frontend (port 3000)

### Task 3.6: Create Ingress
**File:** `k8s/base/ingress.yaml`

- [ ] Create Ingress resource:
  - [ ] Host: `app.sre-lab.local` (or your domain)
  - [ ] Path `/api` routes to api-gateway
  - [ ] Path `/` routes to frontend
  - [ ] Configure TLS with self-signed cert (for learning)

### Task 3.7: Create Horizontal Pod Autoscalers
**File:** `k8s/base/hpa.yaml`

- [ ] Create HPA for api-gateway:
  - [ ] Min replicas: 3
  - [ ] Max replicas: 10
  - [ ] Target CPU: 70%

- [ ] Create HPA for user-service:
  - [ ] Min replicas: 2
  - [ ] Max replicas: 8

### Task 3.8: Create Network Policies
**File:** `k8s/base/network-policies.yaml`

- [ ] Default deny all ingress
- [ ] Allow frontend -> api-gateway
- [ ] Allow api-gateway -> user-service
- [ ] Allow user-service -> postgres (external)
- [ ] Allow user-service -> redis (external)

### Task 3.9: Create Pod Disruption Budgets
**File:** `k8s/base/pdb.yaml`

- [ ] Create PDB for api-gateway (minAvailable: 2)
- [ ] Create PDB for user-service (minAvailable: 1)

---

## Phase 4: Helm Charts 🎭

### Task 4.1: Create Helm Chart Structure
```bash
helm create sre-lab-chart
```

Modify the structure:
```
sre-lab-chart/
├── Chart.yaml
├── values.yaml
├── values-dev.yaml
├── values-prod.yaml
├── templates/
│   ├── _helpers.tpl
│   ├── namespace.yaml
│   ├── configmap.yaml
│   ├── secret.yaml
│   ├── deployments/
│   ├── services/
│   ├── ingress.yaml
│   ├── hpa.yaml
│   ├── networkpolicy.yaml
│   └── pdb.yaml
└── charts/
```

### Task 4.2: Create the Chart.yaml
```yaml
apiVersion: v2
name: sre-lab
description: A Helm chart for SRE Learning Lab
type: application
version: 0.1.0
appVersion: "1.0.0"
```

### Task 4.3: Create values.yaml with All Parameters
```yaml
# Define ALL configurable parameters
replicaCount:
  apiGateway: 3
  userService: 2
  frontend: 2

image:
  apiGateway:
    repository: <your-registry>/api-gateway
    tag: latest
    pullPolicy: IfNotPresent
  # ... etc

resources:
  apiGateway:
    requests:
      cpu: 100m
      memory: 128Mi
    limits:
      cpu: 500m
      memory: 512Mi
  # ... etc

autoscaling:
  enabled: true
  minReplicas: 2
  maxReplicas: 10
  targetCPUUtilizationPercentage: 70

ingress:
  enabled: true
  className: nginx
  hosts:
    - host: app.sre-lab.local
      paths:
        - path: /api
          service: api-gateway
        - path: /
          service: frontend
```

### Task 4.4: Template All Kubernetes Resources
- [ ] Convert all K8s manifests to Helm templates
- [ ] Use `{{ .Values.* }}` for configurable values
- [ ] Use `{{ include "sre-lab.labels" . }}` for labels
- [ ] Use conditionals `{{- if .Values.ingress.enabled }}`

### Task 4.5: Create Environment-Specific Values
- [ ] Create `values-dev.yaml` with smaller resource requests
- [ ] Create `values-prod.yaml` with production settings

### Task 4.6: Test the Chart
```bash
# Lint
helm lint sre-lab-chart

# Template and review
helm template sre-lab sre-lab-chart -f values-dev.yaml

# Dry-run install
helm install sre-lab sre-lab-chart -f values-dev.yaml --dry-run
```

---

## Phase 5: CI/CD Pipeline 🔄

### Task 5.1: Create GitHub Actions Workflows
**File:** `.github/workflows/ci.yaml`

Create a CI pipeline that:
- [ ] Triggers on PR to main branch
- [ ] Runs for each service on changes
- [ ] Runs linting (golangci-lint, ruff/pylint)
- [ ] Runs unit tests
- [ ] Builds Docker images (no push on PR)
- [ ] Runs Trivy vulnerability scan
- [ ] Runs SAST (Semgrep)

### Task 5.2: Create CD Pipeline
**File:** `.github/workflows/cd.yaml`

Create a CD pipeline that:
- [ ] Triggers on merge to main
- [ ] Builds and pushes Docker images
- [ ] Tags images with git SHA
- [ ] Updates Helm values with new image tag
- [ ] Commits changes to GitOps repo (or same repo)
- [ ] Optional: Uses GitHub Actions to deploy

### Task 5.3: Create GitOps Workflow (ArgoCD)
**File:** `argocd/application.yaml`

- [ ] Install ArgoCD in your cluster
- [ ] Create Application manifest
- [ ] Configure sync policy (automated, self-heal)
- [ ] Configure health checks

---

## Phase 6: Observability Stack 📊

### Task 6.1: Install Prometheus Stack
```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm install prometheus prometheus-community/kube-prometheus-stack \
  --namespace monitoring --create-namespace
```

### Task 6.2: Create ServiceMonitors
**File:** `k8s/observability/servicemonitors.yaml`

- [ ] Create ServiceMonitor for api-gateway
- [ ] Create ServiceMonitor for user-service
- [ ] Create ServiceMonitor for frontend
- [ ] Configure scrape interval (30s)
- [ ] Configure relabelings if needed

### Task 6.3: Create PrometheusRules
**File:** `k8s/observability/prometheus-rules.yaml`

Create alerts for:
- [ ] High error rate (5xx > 5% for 5 minutes)
- [ ] High latency (p95 > 1s for 10 minutes)
- [ ] Pod crash looping
- [ ] Memory usage > 90%
- [ ] CPU usage > 90%
- [ ] Database connection errors

### Task 6.4: Create Grafana Dashboards

#### Application Dashboard
**File:** `k8s/observability/dashboards/application.json`

Create dashboard showing:
- [ ] Request rate (RPS) per service
- [ ] Error rate (%) per service
- [ ] Latency (p50, p95, p99) per service
- [ ] Active requests gauge
- [ ] Top endpoints by traffic

#### Infrastructure Dashboard
**File:** `k8s/observability/dashboards/kubernetes.json`

Create dashboard showing:
- [ ] Pod status (running, pending, failed)
- [ ] Container restarts
- [ ] CPU usage per pod
- [ ] Memory usage per pod
- [ ] Network I/O

#### Infrastructure Dashboard
**File:** `k8s/observability/dashboards/infrastructure.json`

Create dashboard showing:
- [ ] Node CPU, Memory, Disk
- [ ] Database connections
- [ ] Redis connections
- [ ] Network traffic

### Task 6.5: Configure Alertmanager
**File:** `k8s/observability/alertmanager-config.yaml`

- [ ] Configure Slack receiver
- [ ] Configure routing (critical -> page, warning -> slack)
- [ ] Configure inhibition rules
- [ ] Configure grouping

### Task 6.6: Create Grafana Dashboard as ConfigMap
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: grafana-dashboards
  namespace: monitoring
  labels:
    grafana_dashboard: "1"
data:
  application.json: |
    { ... dashboard JSON ... }
```

---

## Phase 7: Documentation 📝

### Task 7.1: Create Architecture Document
**File:** `docs/architecture.md`

Document:
- [ ] System architecture diagram
- [ ] Data flow diagram
- [ ] Infrastructure diagram
- [ ] Network topology

### Task 7.2: Create Runbooks
**File:** `docs/runbooks/`

Create runbooks for:
- [ ] High error rate
- [ ] High latency
- [ ] Database connection issues
- [ ] Redis connection issues
- [ ] Pod crash looping
- [ ] Node failure
- [ ] Certificate expiry

### Task 7.3: Create README
**File:** `README.md`

Include:
- [ ] Project overview
- [ ] Prerequisites
- [ ] Quick start guide
- [ ] Deployment instructions
- [ ] Troubleshooting guide

---

## 🐛 Debugging Scenarios

After completing the main deployment, checkout the bug branches to practice debugging!

Each bug branch has a specific issue introduced. Your task is to:
1. Identify the symptom
2. Find the root cause
3. Fix the issue

Available bug branches:
- `bugs/crashloop` - Pod in CrashLoopBackOff
- `bugs/oom-killed` - Memory issues
- `bugs/image-pull` - Image pull failures
- `bugs/configmap-missing` - Missing ConfigMap reference
- `bugs/secret-encoding` - Wrong secret encoding
- `bugs/service-dns` - DNS resolution issues
- `bugs/ingress-path` - Wrong ingress configuration
- `bugs/hpa-metrics` - HPA not working
- `bugs/network-policy` - Network blocking
- `bugs/probe-failure` - Health check failures
- `bugs/resource-quota` - Resource quota exceeded
- `bugs/secret-mount` - Secret not mounted properly

Run this to practice:
```bash
git checkout bugs/crashloop
kubectl apply -f k8s/
# Debug the issue...
```

---

## ✅ Completion Checklist

When you're done, you should have:
- [ ] All services running in Kubernetes
- [ ] Ingress working with TLS
- [ ] HPA scaling based on load
- [ ] Prometheus scraping all services
- [ ] Grafana dashboards showing metrics
- [ ] Alerts configured in Alertmanager
- [ ] CI/CD pipeline building and deploying
- [ ] Completed at least 5 debugging scenarios

---

## 🎓 Interview Prep Questions

After completing this project, be ready to answer:

1. **Architecture:** How would you scale this to handle 100x traffic?
2. **Kubernetes:** What happens when a pod crashes? Walk through the debugging process.
3. **Observability:** How do you know your system is healthy? What metrics matter?
4. **CI/CD:** How do you handle rollbacks? What's your deployment strategy?
5. **SRE:** How would you define SLOs for this application? What would be reasonable targets?
6. **Terraform:** How do you manage state? What's your approach to environment promotion?
7. **Security:** How do you secure this application? What are the attack vectors?

Good luck! 🚀
