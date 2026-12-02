#!/bin/bash
# One command: tools, cluster, test data
set -e
export KUBECONFIG=/workspaces/finance-tracker/terraform/local/kubeconfig
[ -f ingestion-service/.env ] || { echo "Create ingestion-service/.env first"; exit 1; }
./scripts/setup-tools.sh
./scripts/tf-rebuild.sh
kubectl wait --for=condition=Ready pod --all --timeout=180s
./scripts/plaid-sync.sh