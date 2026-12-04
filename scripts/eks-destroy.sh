#!/bin/bash
# Removes everything from EKS safely: the app and monitoring first (load balancer, disks), then terraform destroy
export KUBECONFIG=$HOME/eks-kubeconfig
REGION=eu-north-1
echo "Removing monitoring and the app (this deletes the load balancer and disks)"
helm uninstall m -n monitoring || true
helm uninstall finance-tracker || true
kubectl delete pvc --all || true
kubectl delete pvc --all -n monitoring || true
echo "Waiting 90 seconds for AWS to remove the load balancer and disks"
sleep 90
kubectl get svc -A | grep LoadBalancer || echo "No load balancers left"
echo "Destroying the cluster and network"
terraform -chdir=terraform/eks destroy -auto-approve
echo "Checking nothing is left (all of these should be empty)"
aws eks list-clusters --region $REGION --query clusters
aws elb describe-load-balancers --region $REGION --query 'LoadBalancerDescriptions[].LoadBalancerName'
aws elbv2 describe-load-balancers --region $REGION --query 'LoadBalancers[].LoadBalancerName'
aws ec2 describe-volumes --region $REGION --query 'Volumes[].VolumeId'
aws ec2 describe-nat-gateways --region $REGION --filter Name=state,Values=available --query 'NatGateways[].NatGatewayId'
