#!/bin/bash
# One command: tools, cluster, test data
set -e
export KUBECONFIG=/workspaces/finance-tracker/terraform/local/kubeconfig
[ -f ingestion-service/.env ] || { echo "Create ingestion-service/.env first"; exit 1; }
[ "$(df --output=avail -BG /workspaces | tail -1 | tr -dc 0-9)" -ge 6 ] || { echo "Low disk: run ./scripts/cleanup.sh first"; exit 1; }
./scripts/setup-tools.sh
./scripts/tf-rebuild.sh
kubectl wait --for=condition=Ready pod --all --timeout=180s
./scripts/plaid-sync.sh