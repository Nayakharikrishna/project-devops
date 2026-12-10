#!/usr/bin/env bash

set -euo pipefail
umask 077

AWS_REGION="us-east-1"
EKS_CLUSTER="devops-pulse-eks"
NAMESPACE="devops-pulse"
ADMIN_ROLE_ARN="arn:aws:iam::447267488472:role/DevOpsPulseTerraformRole"

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BOOTSTRAP_DIR="${PROJECT_DIR}/kubernetes/bootstrap"

export AWS_PAGER=""
export KUBECONFIG="$(mktemp)"

trap 'rm -f "$KUBECONFIG"' EXIT

echo "=== Configuring EKS Administrator Access ==="

aws eks update-kubeconfig \
    --region "$AWS_REGION" \
    --name "$EKS_CLUSTER" \
    --assume-role-arn "$ADMIN_ROLE_ARN" \
    --role-arn "$ADMIN_ROLE_ARN" \
    --kubeconfig "$KUBECONFIG"

echo "=== Verifying Administrator Permissions ==="

kubectl auth can-i create namespaces
kubectl auth can-i create roles -n "$NAMESPACE"
kubectl auth can-i create rolebindings -n "$NAMESPACE"

echo "=== Creating Namespace ==="

kubectl apply -f "$BOOTSTRAP_DIR/namespace.yaml"

echo "=== Configuring Kubernetes RBAC ==="

kubectl apply -f "$BOOTSTRAP_DIR/role.yaml"
kubectl apply -f "$BOOTSTRAP_DIR/rolebinding.yaml"

echo "=== Configuring Application Service ==="

kubectl apply -f "$BOOTSTRAP_DIR/service.yaml"

echo "=== Verifying Bootstrap Resources ==="

kubectl get namespace "$NAMESPACE"

kubectl get role,rolebinding,service \
    -n "$NAMESPACE"

echo "Ingress creation deferred until ALB Controller is ready."

echo "Cluster bootstrap completed successfully."
