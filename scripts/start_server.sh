#!/bin/bash
set -euo pipefail
cd /home/ec2-user/app
export APP_VERSION="${DEPLOYMENT_GROUP_ID:-unknown}"
nohup /usr/local/bin/gunicorn -w 2 -b 0.0.0.0:8080 app:app \
  > /var/log/app.log 2>&1 &
disown
