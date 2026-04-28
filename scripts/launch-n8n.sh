#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLATFORM_DIR="${ROOT_DIR}/terraform/03-k3s-platform"
cd "${ROOT_DIR}"

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl no esta instalado."
  exit 1
fi

if ! command -v terraform >/dev/null 2>&1; then
  echo "terraform no esta instalado."
  exit 1
fi

KUBECONFIG_FILE="${KUBECONFIG:-$HOME/.kube/k3s-aws.yaml}"

if [[ ! -f "${KUBECONFIG_FILE}" ]]; then
  echo "No existe kubeconfig: ${KUBECONFIG_FILE}"
  echo "Crea el kubeconfig desde el server K3s antes de ejecutar este script."
  exit 1
fi

export KUBECONFIG="${KUBECONFIG_FILE}"

echo "Validando conexion con cluster Kubernetes..."
if ! kubectl get nodes -o wide; then
  echo "No se pudo conectar al cluster Kubernetes."
  echo "Revisa que KUBECONFIG apunte al cluster K3s AWS y no a Minikube."
  echo "KUBECONFIG actual: ${KUBECONFIG}"
  exit 1
fi

chmod +x ./scripts/setup-n8n.sh ./scripts/validate-n8n.sh

echo "[1/5] Generando manifiestos runtime para n8n"
./scripts/setup-n8n.sh

echo "[2/5] Instalando ingress-nginx base"
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.11.1/deploy/static/provider/cloud/deploy.yaml

echo "[3/5] Forzando NodePort 30080/30443"
kubectl apply -f k8s-apps/platform/nginx-ingress-nodeport.yaml

echo "[4/5] Aplicando n8n"
kubectl apply -f k8s-apps/n8n/namespace.yaml
kubectl apply -f k8s-apps/n8n/generated/secret.generated.yaml
kubectl apply -f k8s-apps/n8n/generated/deployment.generated.yaml
kubectl apply -f k8s-apps/n8n/service.yaml
kubectl apply -f k8s-apps/n8n/ingress.yaml

echo "[5/5] Esperando readiness"
kubectl -n ingress-nginx rollout status deployment/ingress-nginx-controller --timeout=240s
kubectl -n n8n rollout status deployment/n8n --timeout=240s

ALB_DNS="$(terraform -chdir="${PLATFORM_DIR}" output -raw alb_dns_name 2>/dev/null || true)"
if [[ -n "${ALB_DNS}" ]]; then
  echo "n8n disponible en: http://${ALB_DNS}/"
else
  echo "No se pudo leer alb_dns_name; ejecuta: terraform -chdir=terraform/03-k3s-platform output alb_dns_name"
fi

echo "Siguiente paso recomendado: ./scripts/validate-n8n.sh"
