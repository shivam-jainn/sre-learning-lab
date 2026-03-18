#!/bin/bash

# Script to create bug branches for debugging practice
# Each branch introduces a specific production-like issue

BASE_DIR="/home/z/my-project/download/sre-learning-lab"
cd "$BASE_DIR"

# Initialize git repo if not exists
if [ ! -d ".git" ]; then
    git init
    git add .
    git commit -m "Initial commit - working state"
fi

echo "Creating bug branches..."

# ============================================
# BUG 1: CrashLoopBackOff - Wrong command
# ============================================
git checkout -b bugs/crashloop

cat > k8s/bugs/crashloop-deployment.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: user-service-buggy
  namespace: production
spec:
  replicas: 2
  selector:
    matchLabels:
      app: user-service-buggy
  template:
    metadata:
      labels:
        app: user-service-buggy
    spec:
      containers:
      - name: user-service
        image: user-service:latest
        command: ["/app/main"]  # BUG: Wrong path, should be python -m uvicorn
        args: ["--port", "8000"]
        ports:
        - containerPort: 8000
        env:
        - name: DATABASE_URL
          valueFrom:
            secretKeyRef:
              name: db-credentials
              key: connection-string
EOF

git add .
git commit -m "Bug: CrashLoopBackOff - wrong container command"
git checkout main

# ============================================
# BUG 2: OOMKilled - Memory too low
# ============================================
git checkout -b bugs/oom-killed

cat > k8s/bugs/oom-deployment.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api-gateway-buggy
  namespace: production
spec:
  replicas: 3
  selector:
    matchLabels:
      app: api-gateway-buggy
  template:
    metadata:
      labels:
        app: api-gateway-buggy
    spec:
      containers:
      - name: api-gateway
        image: api-gateway:latest
        ports:
        - containerPort: 8080
        resources:
          requests:
            memory: "16Mi"    # BUG: Too low
            cpu: "10m"
          limits:
            memory: "32Mi"    # BUG: Too low, will OOMKill
            cpu: "50m"
EOF

git add .
git commit -m "Bug: OOMKilled - memory limits too low"
git checkout main

# ============================================
# BUG 3: ImagePullBackOff - Wrong image tag
# ============================================
git checkout -b bugs/image-pull

cat > k8s/bugs/image-pull-deployment.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: frontend-buggy
  namespace: production
spec:
  replicas: 2
  selector:
    matchLabels:
      app: frontend-buggy
  template:
    metadata:
      labels:
        app: frontend-buggy
    spec:
      containers:
      - name: frontend
        image: frontend:v2.0.0  # BUG: This tag doesn't exist
        ports:
        - containerPort: 3000
EOF

git add .
git commit -m "Bug: ImagePullBackOff - wrong image tag"
git checkout main

# ============================================
# BUG 4: ConfigMap Missing
# ============================================
git checkout -b bugs/configmap-missing

cat > k8s/bugs/configmap-missing-deployment.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: user-service-buggy
  namespace: production
spec:
  replicas: 2
  selector:
    matchLabels:
      app: user-service-buggy
  template:
    metadata:
      labels:
        app: user-service-buggy
    spec:
      containers:
      - name: user-service
        image: user-service:latest
        ports:
        - containerPort: 8000
        envFrom:
        - configMapRef:
            name: user-service-config  # BUG: This ConfigMap doesn't exist
        - secretRef:
            name: db-credentials
EOF

git add .
git commit -m "Bug: Pod pending - ConfigMap doesn't exist"
git checkout main

# ============================================
# BUG 5: Secret Wrong Encoding
# ============================================
git checkout -b bugs/secret-encoding

cat > k8s/bugs/secret-encoding.yaml << 'EOF'
apiVersion: v1
kind: Secret
metadata:
  name: db-credentials-buggy
  namespace: production
type: Opaque
data:
  # BUG: These are NOT base64 encoded, but marked as 'data' not 'stringData'
  username: admin
  password: SuperSecret123!
  connection-string: postgresql://admin:SuperSecret123!@postgres:5432/users
EOF

git add .
git commit -m "Bug: Secret values not base64 encoded"
git checkout main

# ============================================
# BUG 6: Service DNS Issue
# ============================================
git checkout -b bugs/service-dns

cat > k8s/bugs/dns-deployment.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api-gateway-buggy
  namespace: production
spec:
  replicas: 3
  selector:
    matchLabels:
      app: api-gateway-buggy
  template:
    metadata:
      labels:
        app: api-gateway-buggy
    spec:
      containers:
      - name: api-gateway
        image: api-gateway:latest
        ports:
        - containerPort: 8080
        env:
        - name: USER_SERVICE_URL
          value: "http://user-service:9000"  # BUG: Wrong port (should be 8000)
EOF

git add .
git commit -m "Bug: Service connection fails - wrong port in DNS"
git checkout main

# ============================================
# BUG 7: Ingress Path Wrong
# ============================================
git checkout -b bugs/ingress-path

cat > k8s/bugs/ingress-buggy.yaml << 'EOF'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: app-ingress-buggy
  namespace: production
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /
spec:
  ingressClassName: nginx
  rules:
  - host: app.sre-lab.local
    http:
      paths:
      - path: /user-api    # BUG: Should be /api
        pathType: Prefix
        backend:
          service:
            name: api-gateway
            port:
              number: 8080
      - path: /web         # BUG: Should be /
        pathType: Prefix
        backend:
          service:
            name: frontend
            port:
              number: 3000
EOF

git add .
git commit -m "Bug: Ingress 404 - wrong path configuration"
git checkout main

# ============================================
# BUG 8: HPA Not Working - Metrics Server
# ============================================
git checkout -b bugs/hpa-metrics

cat > k8s/bugs/hpa-buggy.yaml << 'EOF'
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: api-gateway-hpa-buggy
  namespace: production
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: api-gateway
  minReplicas: 3
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
  # BUG: Missing behavior, but the real issue is metrics-server not installed
  # The lab doesn't mention installing metrics-server
EOF

git add .
git commit -m "Bug: HPA not scaling - metrics-server issue"
git checkout main

# ============================================
# BUG 9: Network Policy Blocking
# ============================================
git checkout -b bugs/network-policy

cat > k8s/bugs/network-policy-buggy.yaml << 'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: deny-external-buggy
  namespace: production
spec:
  podSelector:
    matchLabels:
      app: user-service
  policyTypes:
  - Egress
  egress:
  # BUG: Missing DNS egress rule, blocks all external traffic including DNS
  - to:
    - ipBlock:
        cidr: 10.0.0.0/8  # Only internal, blocks external including DNS
EOF

git add .
git commit -m "Bug: DNS resolution fails - NetworkPolicy blocks DNS"
git checkout main

# ============================================
# BUG 10: Probe Failure
# ============================================
git checkout -b bugs/probe-failure

cat > k8s/bugs/probe-deployment.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api-gateway-buggy
  namespace: production
spec:
  replicas: 3
  selector:
    matchLabels:
      app: api-gateway-buggy
  template:
    metadata:
      labels:
        app: api-gateway-buggy
    spec:
      containers:
      - name: api-gateway
        image: api-gateway:latest
        ports:
        - containerPort: 8080
        livenessProbe:
          httpGet:
            path: /healthz    # BUG: Should be /health
            port: 8080
          initialDelaySeconds: 5
          periodSeconds: 10
        readinessProbe:
          httpGet:
            path: /readyz     # BUG: Should be /ready
            port: 8080
          initialDelaySeconds: 5
          periodSeconds: 5
EOF

git add .
git commit -m "Bug: Pod not ready - wrong health check path"
git checkout main

# ============================================
# BUG 11: Resource Quota Exceeded
# ============================================
git checkout -b bugs/resource-quota

cat > k8s/bugs/resource-quota.yaml << 'EOF'
apiVersion: v1
kind: ResourceQuota
metadata:
  name: production-quota-buggy
  namespace: production
spec:
  hard:
    requests.cpu: "500m"     # BUG: Too low for all pods
    requests.memory: "512Mi" # BUG: Too low for all pods
    limits.cpu: "1"
    limits.memory: "1Gi"
    pods: "3"                # BUG: Only 3 pods allowed
EOF

git add .
git commit -m "Bug: Pods pending - ResourceQuota exceeded"
git checkout main

# ============================================
# BUG 12: Secret Mount Issue
# ============================================
git checkout -b bugs/secret-mount

cat > k8s/bugs/secret-mount-deployment.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: user-service-buggy
  namespace: production
spec:
  replicas: 2
  selector:
    matchLabels:
      app: user-service-buggy
  template:
    metadata:
      labels:
        app: user-service-buggy
    spec:
      containers:
      - name: user-service
        image: user-service:latest
        ports:
        - containerPort: 8000
        volumeMounts:
        - name: db-secret
          mountPath: /etc/secrets
          readOnly: true
      volumes:
      - name: db-secret
        secret:
          secretName: database-credentials  # BUG: Wrong secret name
          defaultMode: 0400
EOF

git add .
git commit -m "Bug: Secret not mounted - wrong secret name"
git checkout main

echo "✅ All bug branches created!"
echo ""
echo "Available bug branches:"
echo "  - bugs/crashloop"
echo "  - bugs/oom-killed"
echo "  - bugs/image-pull"
echo "  - bugs/configmap-missing"
echo "  - bugs/secret-encoding"
echo "  - bugs/service-dns"
echo "  - bugs/ingress-path"
echo "  - bugs/hpa-metrics"
echo "  - bugs/network-policy"
echo "  - bugs/probe-failure"
echo "  - bugs/resource-quota"
echo "  - bugs/secret-mount"
echo ""
echo "To practice: git checkout bugs/<name> && kubectl apply -f k8s/"
