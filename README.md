# Wisecow on Kubernetes (Minikube + Docker Hub)

This project packages the upstream AccuKnox Wisecow Bash app, deploys it to Kubernetes, and exposes it through an NGINX Ingress with TLS termination.

Upstream: https://github.com/nyrahul/wisecow

## 1. Prerequisites

- Docker Desktop running
- Git
- Minikube
- kubectl
- OpenSSL
- Docker Hub account and access token
- Windows users: commands below assume PowerShell unless marked otherwise.

## 2. Build and test locally

```bash
docker build -t wisecow:local .
docker run --rm -d --name wisecow-test -p 4499:4499 wisecow:local
curl http://127.0.0.1:4499/
docker rm -f wisecow-test
```

## 3. Push to Docker Hub

Replace `DOCKERHUB_USERNAME` with your Docker Hub username.

```bash
docker login
docker build -t DOCKERHUB_USERNAME/wisecow:v1 .
docker push DOCKERHUB_USERNAME/wisecow:v1
```

Update `k8s/deployment.yaml` image to `DOCKERHUB_USERNAME/wisecow:v1`.

## 4. Start Minikube

```bash
minikube start --driver=docker
kubectl get nodes
minikube addons enable ingress
kubectl get pods -n ingress-nginx
```

Wait until the ingress controller pod is Running.

## 5. Create local TLS certificate

```bash
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout wisecow.local.key -out wisecow.local.crt \
  -subj "/CN=wisecow.local" \
  -addext "subjectAltName=DNS:wisecow.local"

kubectl create namespace wisecow
kubectl create secret tls wisecow-tls \
  --cert=wisecow.local.crt --key=wisecow.local.key \
  -n wisecow
```

This is a self-signed certificate for local assessment/demo use. Browsers will warn until you explicitly trust the certificate. It is not a publicly trusted production certificate.

## 6. Deploy

Edit `k8s/deployment.yaml` and replace `DOCKERHUB_USERNAME` with your actual Docker Hub username.

```bash
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml
kubectl apply -f k8s/ingress.yaml

kubectl get pods -n wisecow
kubectl get svc -n wisecow
kubectl get ingress -n wisecow
```

## 7. Access HTTPS on Windows / Docker driver

In a separate terminal, run:

```bash
kubectl port-forward -n ingress-nginx svc/ingress-nginx-controller 8443:443
```

Add this line to the Windows hosts file (`C:\Windows\System32\drivers\etc\hosts`, edit as Administrator):

```text
127.0.0.1 wisecow.local
```

Open `https://wisecow.local:8443/` in your browser and accept the self-signed certificate warning for this local demo. Or test with:

```bash
curl -k --resolve wisecow.local:8443:127.0.0.1 https://wisecow.local:8443/
```

## 8. GitHub Actions

Create a public GitHub repository and push this project to its `main` branch. In Settings > Secrets and variables > Actions, add:

- `DOCKERHUB_USERNAME`: your Docker Hub username
- `DOCKERHUB_TOKEN`: Docker Hub access token (not your account password)

Every push to `main` builds and pushes both the commit-SHA tag and `latest` to Docker Hub.

### Optional continuous deployment challenge

A GitHub-hosted runner cannot normally reach Minikube running on your personal laptop. To automate deployment safely, install a **self-hosted Linux GitHub Actions runner** on a machine that has `kubectl` configured for this Minikube cluster. Then create repository variable `ENABLE_MINIKUBE_CD` with value `true`. The workflow's deploy job will update the Deployment to the immutable commit-SHA image.

For a local laptop-only Minikube, use the manual `kubectl set image` command after each successful build:

```bash
kubectl set image deployment/wisecow \
  wisecow=DOCKERHUB_USERNAME/wisecow:COMMIT_SHA -n wisecow
kubectl rollout status deployment/wisecow -n wisecow
```

## 9. Bash assessment scripts

```bash
chmod +x scripts/*.sh
./scripts/system_health.sh
./scripts/app_health.sh https://wisecow.local:8443/
```

For the self-signed local certificate, curl may require `-k`; the script intentionally does not disable TLS verification. For a simple local HTTP test, use `./scripts/app_health.sh http://127.0.0.1:4499/`.

## 10. Evidence to capture

- Docker build output and `docker ps`
- Browser or curl response from port 4499
- Docker Hub image tags
- `kubectl get pods,svc,ingress -n wisecow`
- `kubectl get secret wisecow-tls -n wisecow`
- HTTPS response through the Ingress
- GitHub Actions successful build/push run
- Both Bash scripts' output
