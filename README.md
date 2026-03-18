# 🚀 SRE Learning Lab

A complete hands-on learning repository to take you from 1 YOE DevOps to Production-Ready Cloud Engineer/SRE.

## 🎯 Purpose

This repository provides:
1. **Application Code** - Ready-to-deploy microservices (Go API Gateway + Python User Service + React Frontend)
2. **Learning Tasks** - End-to-end exercises to build production infrastructure
3. **Debugging Scenarios** - Bug branches with real production issues to practice troubleshooting

## 📁 Repository Structure

```
sre-learning-lab/
├── apps/
│   ├── api-gateway/          # Go service (API Gateway)
│   │   ├── main.go
│   │   └── go.mod
│   ├── user-service/         # Python FastAPI service
│   │   ├── main.py
│   │   └── requirements.txt
│   └── frontend/             # React web frontend
│       ├── package.json
│       ├── vite.config.js
│       ├── index.html
│       └── src/
├── docs/
│   └── TASKS.md              # All tasks to complete
├── scripts/
│   └── create-bug-branches.sh
└── README.md
```

## 🏗️ Architecture

```
                    ┌─────────────────────────────────────────────────────┐
                    │                    Kubernetes Cluster                │
                    │                                                     │
    ┌───────┐       │  ┌─────────────┐     ┌─────────────┐               │
    │ User  │───────┼──│   Ingress   │────▶│  Frontend   │               │
    │       │       │  │   (nginx)   │     │  (Python)   │               │
    └───────┘       │  └──────┬──────┘     └──────┬──────┘               │
                    │         │                   │                       │
                    │         │ /api/*            │                       │
                    │         ▼                   │                       │
                    │  ┌─────────────┐            │                       │
                    │  │ API Gateway │◀───────────┘                       │
                    │  │    (Go)     │                                    │
                    │  └──────┬──────┘                                    │
                    │         │                                           │
                    │         ▼                                           │
                    │  ┌─────────────┐     ┌─────────────┐               │
                    │  │User Service │────▶│  PostgreSQL │               │
                    │  │  (Python)   │     │   (RDS)     │               │
                    │  └──────┬──────┘     └─────────────┘               │
                    │         │                                           │
                    │         ▼                                           │
                    │  ┌─────────────┐                                    │
                    │  │    Redis    │                                    │
                    │  │ (ElastiCache)│                                   │
                    │  └─────────────┘                                    │
                    │                                                     │
                    └─────────────────────────────────────────────────────┘
```

## 🚀 Quick Start

### Prerequisites
- Docker & Docker Compose
- kubectl
- minikube or kind
- helm
- terraform
- AWS CLI (for cloud deployment)

### 1. Clone and Explore
```bash
git clone <repo-url>
cd sre-learning-lab

# Review the application code
ls -la apps/

# Read all tasks
cat docs/TASKS.md
```

### 2. Local Development (Docker Compose)
```bash
# Create docker-compose.yml (Task 1.2)
docker-compose up -d

# Test the services
curl http://localhost:8080/health
curl http://localhost:8000/health
curl http://localhost:3000/
```

### 3. Kubernetes Deployment
```bash
# Start local cluster
minikube start --cpus=4 --memory=8192

# Create namespace
kubectl create namespace production

# Apply your manifests (after creating them)
kubectl apply -f k8s/base/

# Or use Helm (after creating chart)
helm install sre-lab ./sre-lab-chart -f values-prod.yaml
```

## 📚 Learning Path

### Phase 1: Containerization (Days 1-2)
- Create Dockerfiles for all services
- Create docker-compose.yml for local development
- Test local development environment

### Phase 2: Infrastructure (Days 3-5)
- Create Terraform modules (VPC, EKS, RDS, ElastiCache)
- Deploy to AWS (or use local cluster)
- Configure networking and security

### Phase 3: Kubernetes (Days 6-8)
- Create K8s manifests (Deployments, Services, Ingress)
- Create Helm charts
- Implement HPA, Network Policies, PDBs

### Phase 4: CI/CD (Days 9-10)
- Create GitHub Actions workflows
- Implement GitOps with ArgoCD
- Set up deployment strategies

### Phase 5: Observability (Days 11-13)
- Install Prometheus stack
- Create ServiceMonitors
- Build Grafana dashboards
- Configure Alertmanager

### Phase 6: Debugging Practice (Ongoing)
- Checkout bug branches
- Practice troubleshooting
- Document solutions

## 🐛 Debugging Scenarios

After completing the main deployment, practice with intentional bugs:

```bash
# List all bug branches
git branch -a | grep bugs/

# Example: Practice CrashLoopBackOff debugging
git checkout bugs/crashloop
kubectl apply -f k8s/bugs/

# Debug the issue
kubectl get pods
kubectl describe pod <pod-name>
kubectl logs <pod-name>

# Find the bug, fix it, then try another
git checkout main
git checkout bugs/oom-killed
```

### Available Bug Branches

| Branch | Issue Type | Difficulty |
|--------|-----------|------------|
| `bugs/crashloop` | CrashLoopBackOff | Easy |
| `bugs/oom-killed` | OOMKilled | Easy |
| `bugs/image-pull` | ImagePullBackOff | Easy |
| `bugs/configmap-missing` | Missing ConfigMap | Medium |
| `bugs/secret-encoding` | Secret encoding error | Medium |
| `bugs/service-dns` | DNS resolution | Medium |
| `bugs/ingress-path` | Ingress 404 | Medium |
| `bugs/hpa-metrics` | HPA not scaling | Medium |
| `bugs/network-policy` | Network blocking | Hard |
| `bugs/probe-failure` | Health check issues | Medium |
| `bugs/resource-quota` | Quota exceeded | Medium |
| `bugs/secret-mount` | Volume mount issues | Medium |

## 📖 Tasks Overview

See [docs/TASKS.md](docs/TASKS.md) for detailed instructions on:

1. **Containerization** - Dockerfiles, docker-compose
2. **Infrastructure** - Terraform VPC, EKS, RDS, ElastiCache
3. **Kubernetes** - Deployments, Services, Ingress, HPA
4. **Helm** - Package management, templating
5. **CI/CD** - GitHub Actions, GitOps, ArgoCD
6. **Observability** - Prometheus, Grafana, AlertManager
7. **Documentation** - Architecture, runbooks

## 🎓 What You'll Learn

After completing this project, you will have hands-on experience with:

- ✅ Containerizing applications with Docker
- ✅ Writing production-grade Terraform modules
- ✅ Deploying applications to Kubernetes
- ✅ Creating and managing Helm charts
- ✅ Building CI/CD pipelines with GitHub Actions
- ✅ Implementing GitOps with ArgoCD
- ✅ Setting up observability with Prometheus and Grafana
- ✅ Debugging production issues in Kubernetes
- ✅ Writing runbooks and documentation

## 🔗 Useful Commands

```bash
# Kubernetes
kubectl get all -n production
kubectl describe pod <pod>
kubectl logs <pod> -f
kubectl exec -it <pod> -- /bin/sh
kubectl rollout status deployment/<name>
kubectl rollout undo deployment/<name>

# Helm
helm list
helm history <release>
helm rollback <release> <revision>
helm template <chart> -f values.yaml

# Terraform
terraform init
terraform plan
terraform apply
terraform destroy

# Debugging
kubectl events -n production
kubectl top pods
kubectl top nodes
kubectl get events --sort-by='.lastTimestamp'
```

## 📝 Interview Preparation

After completing this project, prepare for these interview questions:

1. "Walk me through deploying a microservices application to Kubernetes"
2. "How do you handle secrets in Kubernetes?"
3. "What's your approach to monitoring and alerting?"
4. "How would you debug a pod in CrashLoopBackOff?"
5. "Explain your CI/CD pipeline design"
6. "How do you handle database migrations in production?"
7. "What's your strategy for rolling updates?"

## 📄 License

MIT License - Use this for learning and interview preparation!

---

**Good luck with your Cloud Engineer / SRE interview! 🚀**
