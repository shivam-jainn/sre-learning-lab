# 🚀 SRE Debugging Cheat Sheet

## Kubernetes Pod Debugging

### Pod States
| State | Meaning | Common Causes |
|-------|---------|---------------|
| `Pending` | Not scheduled | Resource constraints, taints, PVC binding |
| `Running` | Containers running | Normal state |
| `Succeeded` | Completed (Jobs) | Normal for Jobs |
| `Failed` | At least one container failed | App error, OOM, liveness probe |
| `Unknown` | Node communication issue | Node down, network partition |

### Common Issues

#### CrashLoopBackOff
```bash
# Check what happened
kubectl describe pod <pod> -n <namespace>
kubectl logs <pod> -n <namespace> --previous  # Logs from crashed container

# Common causes:
# - Application error (check logs)
# - Missing ConfigMap/Secret
# - Wrong command/entrypoint
# - Missing dependencies
```

#### OOMKilled
```bash
# Check if OOMKilled
kubectl describe pod <pod> | grep -A5 "Last State"

# Solution: Increase memory limits
resources:
  limits:
    memory: "512Mi"  # Increase this
```

#### ImagePullBackOff
```bash
# Check image name and credentials
kubectl describe pod <pod> | grep -A10 "Events"

# Common causes:
# - Wrong image name/tag
# - Missing imagePullSecrets
# - Private registry auth issue
```

#### Pending Forever
```bash
# Check why it's not scheduled
kubectl describe pod <pod> | grep -A20 "Events"

# Common causes:
# - Insufficient resources (CPU/memory)
# - Node selectors don't match
# - Taints/tolerations mismatch
# - PVC not bound
```

---

## Kubernetes Service Debugging

### DNS Issues
```bash
# Test DNS resolution
kubectl run -it --rm debug --image=busybox -- nslookup <service-name>

# Check DNS pods
kubectl get pods -n kube-system -l k8s-app=kube-dns

# Test from within cluster
kubectl run -it --rm debug --image=curlimages/curl -- curl http://<service-name>:<port>/health
```

### Service Not Reachable
```bash
# Check endpoints
kubectl get endpoints <service-name>

# If no endpoints, check labels match
kubectl get pods -l app=<expected-label>

# Check service selector
kubectl describe svc <service-name> | grep Selector
```

---

## Ingress Debugging

### 404 Errors
```bash
# Check ingress configuration
kubectl describe ingress <name>

# Check ingress controller logs
kubectl logs -n ingress-nginx -l app.kubernetes.io/name=ingress-nginx

# Check ingress class
kubectl get ingressclass
```

### Certificate Issues
```bash
# Check certificate (if using cert-manager)
kubectl get certificate
kubectl describe certificate <name>

# Check cert-manager logs
kubectl logs -n cert-manager -l app=cert-manager
```

---

## Observability Debugging

### Prometheus Not Scraping
```bash
# Check ServiceMonitor
kubectl get servicemonitor -n monitoring
kubectl describe servicemonitor <name>

# Check Prometheus targets
# Open Prometheus UI → Status → Targets

# Common causes:
# - Wrong labels on ServiceMonitor
# - Missing Service labels
# - Namespace mismatch
```

### Grafana Dashboard Empty
```bash
# Check Prometheus datasource
# Grafana → Configuration → Data Sources

# Test query in Prometheus directly
# Check time range in Grafana
# Check labels in query match actual metrics
```

### HPA Not Working
```bash
# Check HPA status
kubectl describe hpa <name>

# Check metrics server
kubectl get pods -n kube-system | grep metrics-server
kubectl top pods  # Should return data

# If no metrics-server, install it
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
```

---

## Database Connection Issues

### PostgreSQL
```bash
# Test connection from pod
kubectl run -it --rm debug --image=postgres -- psql -h <host> -U <user> -d <db>

# Check credentials
kubectl get secret <secret-name> -o jsonpath='{.data.password}' | base64 -d

# Common causes:
# - Wrong host (check service name/external endpoint)
# - Wrong port
# - Credentials incorrect
# - SSL required but not configured
```

### Redis
```bash
# Test connection
kubectl run -it --rm debug --image=redis -- redis-cli -h <host> ping

# Check if password protected
redis-cli -h <host> -a <password> ping
```

---

## Terraform Debugging

### State Issues
```bash
# List resources in state
terraform state list

# Remove stuck resource
terraform state rm <resource>

# Import existing resource
terraform import <resource> <id>

# Force unlock state
terraform force-unlock <lock-id>
```

### Debug Mode
```bash
# Enable detailed logging
export TF_LOG=DEBUG
terraform apply
```

---

## Quick Reference Commands

### Get Everything
```bash
# All resources in namespace
kubectl get all,configmaps,secrets,pvc,ingress,hpa -n <namespace>

# All pods with wide output
kubectl get pods -o wide

# Watch pods
kubectl get pods -w

# Events sorted by time
kubectl get events --sort-by='.lastTimestamp'
```

### Resource Usage
```bash
# Top pods
kubectl top pods

# Top nodes
kubectl top nodes

# Describe with events
kubectl describe <resource> <name>
```

### Logs
```bash
# Stream logs
kubectl logs -f <pod>

# Previous container logs
kubectl logs <pod> --previous

# All containers
kubectl logs <pod> --all-containers

# Specific container
kubectl logs <pod> -c <container>
```

### Exec/Port-Forward
```bash
# Shell into pod
kubectl exec -it <pod> -- /bin/sh

# Port forward
kubectl port-forward svc/<service> <local-port>:<remote-port>

# Port forward to pod
kubectl port-forward <pod> <local>:<remote>
```

---

## Common Fix Patterns

### Fix CrashLoopBackOff
```yaml
# 1. Check if command is correct
command: ["python", "-m", "uvicorn", "main:app", "--host", "0.0.0.0"]

# 2. Add startup probe for slow apps
startupProbe:
  httpGet:
    path: /health
    port: 8000
  failureThreshold: 30
  periodSeconds: 10
```

### Fix OOMKilled
```yaml
# Increase limits (be generous first, then optimize)
resources:
  requests:
    memory: "256Mi"
  limits:
    memory: "512Mi"  # Start higher, optimize later
```

### Fix DNS
```yaml
# Ensure service name matches
# Service name: user-service
# Connection: http://user-service:8000 (not user_service or user-service-svc)
```

### Fix Probes
```yaml
# Match actual health endpoint
livenessProbe:
  httpGet:
    path: /health  # NOT /healthz or /api/health
    port: 8080     # Correct port
```

---

## Investigation Workflow

1. **Identify the symptom**
   ```bash
   kubectl get pods -n <namespace>
   kubectl describe pod <problem-pod>
   ```

2. **Check logs**
   ```bash
   kubectl logs <pod> --previous
   kubectl logs <pod> -c <container>
   ```

3. **Check events**
   ```bash
   kubectl get events --sort-by='.lastTimestamp'
   ```

4. **Check dependencies**
   ```bash
   kubectl get configmap,secret,pvc
   kubectl get endpoints
   ```

5. **Test connectivity**
   ```bash
   kubectl run -it --rm debug --image=curlimages/curl -- curl http://<service>/health
   ```

6. **Check resources**
   ```bash
   kubectl top pods
   kubectl describe resourcequota
   ```

7. **Fix and verify**
   ```bash
   kubectl apply -f fixed-manifest.yaml
   kubectl rollout status deployment/<name>
   ```
