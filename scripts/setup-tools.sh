#!/bin/bash
# Installs kind and terraform if they are missing (fresh Codespace)
set -e
if ! command -v kind >/dev/null; then
curl -Lo /tmp/kind https://kind.sigs.k8s.io/dl/v0.24.0/kind-linux-amd64
chmod +x /tmp/kind
sudo mv /tmp/kind /usr/local/bin/kind
fi
if ! command -v terraform >/dev/null; then
curl -fsSL https://releases.hashicorp.com/terraform/1.17.1/terraform_1.17.1_linux_amd64.zip -o /tmp/tf.zip
unzip -o /tmp/tf.zip -d /tmp/tfbin
sudo mv /tmp/tfbin/terraform /usr/local/bin/terraform
fi
kind version
terraform version