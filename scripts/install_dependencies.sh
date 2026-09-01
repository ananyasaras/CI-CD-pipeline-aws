#!/bin/bash
set -euo pipefail
dnf install -y python3 python3-pip
pip3 install -r /home/ec2-user/app/requirements.txt
