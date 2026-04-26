#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="n8n"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLATFORM_DIR="${ROOT_DIR}/terraform/03-k3s-platform"

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl no esta instalado."
  exit 1
fi

echo "[1/6] Nodos"
kubectl get nodes -o wide

echo "[2/6] Ingress NGINX"
kubectl -n ingress-nginx get svc ingress-nginx-controller

echo "[3/6] Recursos n8n"
kubectl -n "${NAMESPACE}" get pods,svc,ingress

echo "[4/6] Estado del deployment"
kubectl -n "${NAMESPACE}" rollout status deployment/n8n --timeout=180s

echo "[5/6] Secret"
kubectl -n "${NAMESPACE}" get secret n8n-secret

echo "[6/6] Probar endpoint ALB"
if command -v terraform >/dev/null 2>&1; then
  ALB_DNS="$(terraform -chdir="${PLATFORM_DIR}" output -raw alb_dns_name 2>/dev/null || true)"
  if [[ -n "${ALB_DNS}" ]]; then
    curl -sS -I "http://${ALB_DNS}/" | head -n 1
  else
    echo "No se pudo leer alb_dns_name desde terraform output."
  fi
else
  echo "terraform no esta disponible, omitiendo prueba HTTP de ALB."
fi

echo "Validacion finalizada."
