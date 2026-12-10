#!/usr/bin/env bash

set -euo pipefail
umask 077

AWS_REGION="us-east-1"
NAMESPACE="devops-pulse"
ADMIN_ROLE_ARN="arn:aws:iam::447267488472:role/DevOpsPulseTerraformRole"

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="${PROJECT_DIR}/terraform/envs/dev"
INGRESS_FILE="${PROJECT_DIR}/kubernetes/bootstrap/ingress.yaml"

TEMP_DIR="$(mktemp -d)"
export KUBECONFIG="${TEMP_DIR}/kubeconfig"
export AWS_PAGER=""

trap 'rm -rf "$TEMP_DIR"' EXIT

echo "=== Discovering Infrastructure ==="

EKS_CLUSTER="$(terraform -chdir="$TF_DIR" output -raw cluster_name)"
ALB_SG_ID="$(terraform -chdir="$TF_DIR" output -raw alb_security_group_id)"

[[ -n "$EKS_CLUSTER" ]]
[[ "$ALB_SG_ID" =~ ^sg-[a-f0-9]+$ ]]

echo "EKS Cluster: $EKS_CLUSTER"
echo "ALB Security Group: $ALB_SG_ID"

echo "=== Configuring Administrator Access ==="

aws eks update-kubeconfig \
  --region "$AWS_REGION" \
  --name "$EKS_CLUSTER" \
  --assume-role-arn "$ADMIN_ROLE_ARN" \
  --role-arn "$ADMIN_ROLE_ARN" \
  --kubeconfig "$KUBECONFIG"

echo "=== Verifying Prerequisites ==="

kubectl rollout status \
  deployment/aws-load-balancer-controller \
  -n kube-system \
  --timeout=300s

kubectl get ingressclass alb
kubectl get service devops-pulse -n "$NAMESPACE"

echo "=== Rendering Ingress Manifest ==="

grep -q 'ALB_SECURITY_GROUP_ID' "$INGRESS_FILE"

sed "s/ALB_SECURITY_GROUP_ID/${ALB_SG_ID}/g" \
  "$INGRESS_FILE" > "${TEMP_DIR}/ingress.yaml"

if grep -q 'ALB_SECURITY_GROUP_ID' "${TEMP_DIR}/ingress.yaml"; then
  echo "ERROR: Unresolved security group placeholder"
  exit 1
fi

echo "=== Server-Side Validation ==="

kubectl apply \
  --dry-run=server \
  -f "${TEMP_DIR}/ingress.yaml"

echo "=== Deploying Ingress ==="

kubectl apply -f "${TEMP_DIR}/ingress.yaml"

kubectl get ingress devops-pulse -n "$NAMESPACE"

echo "Ingress submitted successfully."
echo "ALB provisioning and target health verification are pending."
