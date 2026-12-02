#!/bin/bash
# Frees Codespace disk space: deletes the cluster and unused Docker data
kind delete cluster --name finance-tf
docker system prune -a -f --volumes
rm -rf ~/.cache
df -h /workspaces