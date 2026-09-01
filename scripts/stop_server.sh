#!/bin/bash
set -euo pipefail
# Ignore failure if the service isn't running yet (first deploy).
pkill -f "gunicorn.*app:app" || true
sleep 2
