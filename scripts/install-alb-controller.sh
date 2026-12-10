#!/usr/bin/env bash

set -euo pipefail
umask 077

AWS_REGION="us-east-1"
CHART_VERSION="1.14.1"
ADMIN_ROLE_ARN="arn:aws:iam::447267488472:role/DevOpsPulseTerraformRole"

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="${PROJECT_DIR}/terraform/envs/dev"
VALUES_FILE="${PROJECT_DIR}/helm/aws-load-balancer-controller/values.yaml"

export AWS_PAGER=""
export KUBECONFIG="$(mktemp)"

trap 'rm -f "$KUBECONFIG"' EXIT

echo "=== Discovering Terraform Infrastructure ==="

EKS_CLUSTER="$(terraform -chdir="$TF_DIR" output -raw cluster_name)"
VPC_ID="$(terraform -chdir="$TF_DIR" output -raw vpc_id)"

[[ -n "$EKS_CLUSTER" ]]
[[ "$VPC_ID" =~ ^vpc-[a-f0-9]+$ ]]

echo "EKS Cluster: $EKS_CLUSTER"
echo "VPC ID: $VPC_ID"

echo "=== Configuring EKS Administrator Access ==="

aws eks update-kubeconfig \
  --region "$AWS_REGION" \
  --name "$EKS_CLUSTER" \
  --assume-role-arn "$ADMIN_ROLE_ARN" \
  --role-arn "$ADMIN_ROLE_ARN" \
  --kubeconfig "$KUBECONFIG"

echo "=== Verifying Pod Identity Agent ==="

kubectl rollout status \
  daemonset/eks-pod-identity-agent \
  -n kube-system \
  --timeout=300s

echo "=== Configuring Helm Repository ==="

helm repo add eks https://aws.github.io/eks-charts --force-update
helm repo update eks

echo "=== Installing AWS Load Balancer Controller ==="

helm upgrade --install aws-load-balancer-controller \
  eks/aws-load-balancer-controller \
  --version "$CHART_VERSION" \
  --namespace kube-system \
  --values "$VALUES_FILE" \
  --set-string clusterName="$EKS_CLUSTER" \
  --set-string region="$AWS_REGION" \
  --set-string vpcId="$VPC_ID" \
  --atomic \
  --wait \
  --timeout 10m

echo "=== Verifying Controller Deployment ==="

kubectl rollout status \
  deployment/aws-load-balancer-controller \
  -n kube-system \
  --timeout=300s

kubectl get deployment aws-load-balancer-controller -n kube-system

kubectl get pods -n kube-system \
  -l app.kubernetes.io/name=aws-load-balancer-controller

kubectl get ingressclass alb

echo "AWS Load Balancer Controller installation completed successfully."
