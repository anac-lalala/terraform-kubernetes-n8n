#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Uso: ./scripts/get-kubeconfig.sh <K3S_SERVER_PUBLIC_IP_O_DNS>"
  exit 1
fi

SERVER_ENDPOINT="$1"

sudo cat /etc/rancher/k3s/k3s.yaml | sed "s/127.0.0.1/${SERVER_ENDPOINT}/g"
