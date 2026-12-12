#!/usr/bin/env bash
# Linux / macOS / WSL / Git Bash twin of run-ansible.bat: runs Ansible inside a Docker container.
# Usage:   ./ansible/run-ansible.sh ansible todo -m ping
#          ./ansible/run-ansible.sh ansible-playbook playbook.yml
# Needs: Docker, and your private key at ~/.ssh/todo_vps
set -euo pipefail
cd "$(dirname "$0")/.."
docker run --rm -it \
  -e ANSIBLE_CONFIG=/work/ansible/ansible.cfg \
  -v "$PWD:/work" \
  -v "$HOME/.ssh/todo_vps:/tmp/todo_vps:ro" \
  -w /work/ansible \
  python:3.12-slim bash -c "pip install -q ansible-core && apt-get update -qq >/dev/null && apt-get install -y -qq openssh-client >/dev/null && mkdir -p /root/.ssh && cp /tmp/todo_vps /root/.ssh/todo_vps && chmod 600 /root/.ssh/todo_vps && $*"
