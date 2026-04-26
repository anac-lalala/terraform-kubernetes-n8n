#!/usr/bin/env bash
set -euxo pipefail

export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y curl

cat >/usr/local/bin/join-k3s-worker.sh <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "Uso: sudo /usr/local/bin/join-k3s-worker.sh <K3S_SERVER_PRIVATE_IP> <K3S_TOKEN>"
  exit 1
fi

K3S_SERVER_IP="$1"
K3S_TOKEN_VALUE="$2"

curl -sfL https://get.k3s.io | K3S_URL="https://${K3S_SERVER_IP}:6443" K3S_TOKEN="${K3S_TOKEN_VALUE}" sh -
EOF

chmod +x /usr/local/bin/join-k3s-worker.sh
