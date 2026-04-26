#!/usr/bin/env bash
set -euo pipefail

# Generates n8n runtime manifests using Terraform outputs and optional env overrides.
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NETWORK_DIR="${ROOT_DIR}/terraform/01-network"
DATABASE_DIR="${ROOT_DIR}/terraform/02-database"
PLATFORM_DIR="${ROOT_DIR}/terraform/03-k3s-platform"
APP_DIR="${ROOT_DIR}/k8s-apps/n8n"
cd "${ROOT_DIR}"

if ! command -v terraform >/dev/null 2>&1; then
  echo "terraform no esta instalado en esta maquina."
  exit 1
fi

if ! terraform -chdir="${PLATFORM_DIR}" output -raw alb_dns_name >/dev/null 2>&1; then
  echo "No se encontraron outputs de Terraform en ${PLATFORM_DIR}. Ejecuta terraform apply primero."
  exit 1
fi

read_output() {
  local stack_dir="$1"
  local output_name="$2"
  python3 - "$stack_dir" "$output_name" <<'PY'
import json
import subprocess
import sys

stack_dir = sys.argv[1]
output_name = sys.argv[2]
result = subprocess.check_output(["terraform", f"-chdir={stack_dir}", "output", "-json"], text=True)
data = json.loads(result)
print(data[output_name]["value"])
PY
}

ALB_DNS="${N8N_ALB_DNS:-$(read_output "${PLATFORM_DIR}" "alb_dns_name")}"
DB_HOST="${N8N_DB_HOST:-$(read_output "${DATABASE_DIR}" "database_private_ip")}"
DB_PORT="${N8N_DB_PORT:-5432}"
DB_NAME="${N8N_DB_NAME:-$(read_output "${DATABASE_DIR}" "n8n_db_name")}"
DB_USER="${N8N_DB_USER:-$(read_output "${DATABASE_DIR}" "n8n_db_user")}"
DB_PASSWORD="${N8N_DB_PASSWORD:-$(read_output "${DATABASE_DIR}" "n8n_db_password")}"
if command -v openssl >/dev/null 2>&1; then
  DEFAULT_N8N_ENCRYPTION_KEY="$(openssl rand -hex 32)"
else
  DEFAULT_N8N_ENCRYPTION_KEY="$(date +%s)-n8n-change-me"
fi
N8N_ENCRYPTION_KEY="${N8N_ENCRYPTION_KEY:-${DEFAULT_N8N_ENCRYPTION_KEY}}"

mkdir -p "${APP_DIR}/generated"

sed "s|REPLACE_ME_ALB_DNS|${ALB_DNS}|g" "${APP_DIR}/deployment.yaml" > "${APP_DIR}/generated/deployment.generated.yaml"

cat >"${APP_DIR}/generated/secret.generated.yaml" <<EOF
apiVersion: v1
kind: Secret
metadata:
  name: n8n-secret
  namespace: n8n
type: Opaque
stringData:
  DB_POSTGRESDB_HOST: "${DB_HOST}"
  DB_POSTGRESDB_PORT: "${DB_PORT}"
  DB_POSTGRESDB_DATABASE: "${DB_NAME}"
  DB_POSTGRESDB_USER: "${DB_USER}"
  DB_POSTGRESDB_PASSWORD: "${DB_PASSWORD}"
  N8N_ENCRYPTION_KEY: "${N8N_ENCRYPTION_KEY}"
EOF

cat <<EOF
Manifiestos generados:
- k8s-apps/n8n/generated/deployment.generated.yaml
- k8s-apps/n8n/generated/secret.generated.yaml

Siguiente paso:
kubectl apply -f k8s-apps/n8n/namespace.yaml
kubectl apply -f k8s-apps/n8n/generated/secret.generated.yaml
kubectl apply -f k8s-apps/n8n/generated/deployment.generated.yaml
kubectl apply -f k8s-apps/n8n/service.yaml
kubectl apply -f k8s-apps/n8n/ingress.yaml

Verificacion:
kubectl -n n8n get pods -o wide
kubectl -n n8n get ingress
EOF
