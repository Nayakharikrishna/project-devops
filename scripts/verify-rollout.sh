#!/usr/bin/env bash

set -euo pipefail

NAMESPACE="${1:?Namespace is required}"
DEPLOYMENT="${2:?Deployment name is required}"
PREVIOUS_REVISION="${3:-}"
ROLLOUT_TIMEOUT="300s"

echo "Monitoring deployment: $DEPLOYMENT"

if kubectl rollout status "deployment/$DEPLOYMENT" \
    -n "$NAMESPACE" \
    --timeout="$ROLLOUT_TIMEOUT"; then

    echo "Deployment rollout successful."
    exit 0
fi

echo "ERROR: Deployment rollout failed."

echo "=== Deployment Diagnostics ==="

kubectl describe deployment "$DEPLOYMENT" \
    -n "$NAMESPACE" || true

echo "=== Pod Status ==="

kubectl get pods -n "$NAMESPACE" -o wide || true

echo "=== Kubernetes Events ==="

kubectl get events -n "$NAMESPACE" \
    --sort-by=.lastTimestamp || true

if [[ -z "$PREVIOUS_REVISION" ]]; then
    echo "No previous revision available."
    echo "Manual investigation required."
    exit 1
fi

echo "Rolling back to revision: $PREVIOUS_REVISION"

if ! kubectl rollout undo "deployment/$DEPLOYMENT" \
    -n "$NAMESPACE" \
    --to-revision="$PREVIOUS_REVISION"; then

    echo "CRITICAL: Rollback execution failed."
    exit 2
fi

if kubectl rollout status "deployment/$DEPLOYMENT" \
    -n "$NAMESPACE" \
    --timeout="$ROLLOUT_TIMEOUT"; then

    echo "Rollback completed successfully."
    echo "Original deployment failed."
    exit 1
else
    echo "CRITICAL: Rollback verification failed."
    exit 2
fi
