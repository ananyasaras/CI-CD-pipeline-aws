#!/bin/bash
set -euo pipefail

# CodeDeploy treats a non-zero exit here as a failed deployment and, when
# the deployment group has automatic rollback enabled, triggers a rollback
# to the last known-good revision.

MAX_ATTEMPTS=10
for i in $(seq 1 "$MAX_ATTEMPTS"); do
  if curl -sf http://localhost:8080/health > /dev/null; then
    echo "Health check passed on attempt $i"
    exit 0
  fi
  echo "Health check attempt $i/$MAX_ATTEMPTS failed, retrying..."
  sleep 3
done

echo "Health check failed after $MAX_ATTEMPTS attempts — failing deployment"
exit 1
