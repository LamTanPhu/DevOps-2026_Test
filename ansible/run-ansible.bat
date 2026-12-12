@echo off
rem Runs Ansible inside a Docker container (no WSL or Python needed on Windows).
rem Usage:   ansible\run-ansible.bat ansible todo -m ping
rem          ansible\run-ansible.bat ansible-playbook playbook.yml
rem Needs: Docker Desktop running, and your private key at %USERPROFILE%\.ssh\todo_vps
pushd "%~dp0.."
docker run --rm -it ^
  -e ANSIBLE_CONFIG=/work/ansible/ansible.cfg ^
  -v "%cd%:/work" ^
  -v "%USERPROFILE%\.ssh\todo_vps:/tmp/todo_vps:ro" ^
  -w /work/ansible ^
  python:3.12-slim bash -c "pip install -q ansible-core && apt-get update -qq >/dev/null && apt-get install -y -qq openssh-client >/dev/null && mkdir -p /root/.ssh && cp /tmp/todo_vps /root/.ssh/todo_vps && chmod 600 /root/.ssh/todo_vps && %*"
popd
