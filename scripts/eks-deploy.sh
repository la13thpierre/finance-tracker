#!/bin/bash
# Deploys the app to EKS: push images to ECR, connect kubectl, create secrets, install with Helm
set -e
REGION=eu-north-1
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
REGISTRY=$ACCOUNT.dkr.ecr.$REGION.amazonaws.com
CLUSTER=$(terraform -chdir=terraform/eks output -raw cluster_name)
echo "Logging in to ECR"
aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin $REGISTRY
for s in auth-service ingestion-service categorization-service reporting-service frontend; do
echo "Building and pushing $s"
docker build -q -t $REGISTRY/finance-tracker/$s:latest ./$s
docker push -q $REGISTRY/finance-tracker/$s:latest
docker rmi $REGISTRY/finance-tracker/$s:latest
done
echo "Connecting kubectl to EKS"
export KUBECONFIG=$HOME/eks-kubeconfig
aws eks update-kubeconfig --region $REGION --name $CLUSTER --kubeconfig $KUBECONFIG
echo "Creating secrets"
set -a; . ingestion-service/.env; set +a
kubectl create secret generic finance-secrets --dry-run=client -o yaml --from-literal=DATABASE_URL=postgres://finance:finance@postgres-service:5432/finance_tracker --from-literal=JWT_SECRET=$(openssl rand -hex 24) --from-literal=POSTGRES_PASSWORD=finance | kubectl apply -f -
kubectl create secret generic plaid-secrets --dry-run=client -o yaml --from-literal=client-id=$PLAID_CLIENT_ID --from-literal=secret=$PLAID_SECRET | kubectl apply -f -
echo "Installing the app with Helm"
sed "s/ACCOUNT_ID/$ACCOUNT/g" k8s/values-eks.yaml > /tmp/values-eks.yaml
helm upgrade --install finance-tracker k8s/helm/finance-tracker -f /tmp/values-eks.yaml
kubectl wait --for=condition=Ready pod --all --timeout=300s
echo "Waiting for the load balancer address (a few minutes)"
until [ -n "$(kubectl get svc frontend-service -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')" ]; do sleep 10; done
echo "Loading test data"
kubectl port-forward svc/ingestion-service 4002:4002 >/dev/null 2>&1 &
PF=$!
sleep 5
ID=$(curl -s -X POST localhost:4002/dev/plaid-sandbox-connect | sed 's/.*"item_id":"\([^"]*\)".*/\1/')
echo "item: $ID"
sleep 20
curl -s -X POST localhost:4002/sync/$ID
echo
kill $PF
echo "Open: http://$(kubectl get svc frontend-service -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')"
echo "For kubectl in your terminal run: export KUBECONFIG=$HOME/eks-kubeconfig"
