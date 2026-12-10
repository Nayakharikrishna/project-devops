#!/usr/bin/env bash

set -euo pipefail
umask 077

AWS_REGION="us-east-1"
NAMESPACE="devops-pulse"
ADMIN_ROLE_ARN="arn:aws:iam::447267488472:role/DevOpsPulseTerraformRole"

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="${PROJECT_DIR}/terraform/envs/dev"

TEMP_DIR="$(mktemp -d)"
export KUBECONFIG="${TEMP_DIR}/kubeconfig"
export AWS_PAGER=""

trap 'rm -rf "$TEMP_DIR"' EXIT

EKS_CLUSTER="$(terraform -chdir="$TF_DIR" output -raw cluster_name)"
VPC_ID="$(terraform -chdir="$TF_DIR" output -raw vpc_id)"

[[ "$EKS_CLUSTER" == "devops-pulse-eks" ]]
[[ "$VPC_ID" =~ ^vpc-[a-f0-9]+$ ]]

echo "Cluster: $EKS_CLUSTER"
echo "VPC: $VPC_ID"

read -r -p "Type DELETE to confirm cluster cleanup: " CONFIRM

[[ "$CONFIRM" == "DELETE" ]] || exit 1

aws eks update-kubeconfig \
  --region "$AWS_REGION" \
  --name "$EKS_CLUSTER" \
  --assume-role-arn "$ADMIN_ROLE_ARN" \
  --role-arn "$ADMIN_ROLE_ARN" \
  --kubeconfig "$KUBECONFIG"

echo "=== Deleting Application Ingress ==="

kubectl delete ingress devops-pulse \
  -n "$NAMESPACE" \
  --ignore-not-found \
  --wait=true \
  --timeout=600s

echo "=== Verifying AWS Load Balancer Cleanup ==="

(
  set -euo pipefail

  read -r AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN <<< "$(aws sts assume-role \
    --role-arn "$ADMIN_ROLE_ARN" \
    --role-session-name cluster-cleanup \
    --query 'Credentials.[AccessKeyId,SecretAccessKey,SessionToken]' \
    --output text)"

  export AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN

  for attempt in $(seq 1 60); do

    LB_COUNT="$(aws elbv2 describe-load-balancers \
      --region "$AWS_REGION" \
      --query "length(LoadBalancers[?VpcId=='${VPC_ID}'])" \
      --output json)"

    TG_COUNT="$(aws elbv2 describe-target-groups \
      --region "$AWS_REGION" \
      --query "length(TargetGroups[?VpcId=='${VPC_ID}'])" \
      --output json)"

    echo "Load balancers: $LB_COUNT | Target groups: $TG_COUNT"

    if [[ "$LB_COUNT" == "0" && "$TG_COUNT" == "0" ]]; then
      exit 0
    fi

    sleep 15
  done

  echo "ERROR: AWS load balancer resources remain."
  exit 1
)

echo "=== Uninstalling ALB Controller ==="

helm uninstall aws-load-balancer-controller \
  --namespace kube-system \
  --wait \
  --timeout 5m

echo "Kubernetes cleanup completed successfully."
echo "Terraform destroy can now be performed separately."
