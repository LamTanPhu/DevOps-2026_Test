# Todo App - DevOps final project (Cybersoft)

A MERN todo app (React + Express + MongoDB) used as the sample application for a complete DevOps pipeline:
Docker, GitHub Actions, Jenkins, Prometheus + Grafana, Terraform (DigitalOcean) and Ansible.

```
                       git push
                          |
        +-----------------+------------------+
        v                                    v
  GitHub Actions                          Jenkins
  CI: test, build, lint, smoke test       CI: Jenkinsfile.ci
  CD: cd.yml                              CD: Jenkinsfile.cd
        |  build + push images                |  build + push images
        v                                    v
              Docker Hub (todo-backend, todo-frontend)
                          |  docker compose pull && up -d --wait   (over SSH)
                          v
   +------------------------ VPS (DigitalOcean droplet) ------------------------+
   |  created by Terraform, configured by Ansible                                |
   |                                                                             |
   |  :80  nginx + React --/api--> Express :8000 --> MongoDB                     |
   |  :3001 Grafana --> Prometheus --> node-exporter (hardware)                  |
   |                               --> mongodb-exporter (database status)        |
   +-----------------------------------------------------------------------------+
```

## 1. Requirement checklist (for the examiner)

| # | Requirement from the assignment | Where it is | How to verify |
|---|---|---|---|
| 1 | Use Docker to install all apps / projects | everything runs in containers, including Jenkins and monitoring | `docker compose ps` |
| 2 | Package with Dockerfile and docker-compose | `backend/Dockerfile`, `frontend/Dockerfile`, `docker-compose.yml` (local, builds from source), `docker-compose.prod.yml` (VPS, pulls images) | `docker compose up -d --build` |
| 3a | GitHub Actions workflows to auto deploy | `.github/workflows/ci.yml` (tests, build, lint, validates Terraform/Ansible, full smoke test) and `.github/workflows/cd.yml` (push to Docker Hub, deploy to the VPS over SSH, verify) | Actions tab |
| 3b | Jenkins pipeline to auto deploy | `Jenkinsfile.ci` (validate, test, build) and `Jenkinsfile.cd` (build, push, deploy, verify); Jenkins itself in `jenkins/` | Jenkins UI, jobs `todo-ci` and `todo-cd` |
| 4 | Grafana + Prometheus monitoring of hardware and database | `monitoring/` and the monitoring services in the compose files. Dashboard "Todo App - Hardware & MongoDB": CPU, RAM, disk, network, load, MongoDB up/connections/operations. Alert rules in `monitoring/prometheus/alerts.yml` | Grafana `:3001`, Prometheus `:9090` |
| 5 | Terraform to create the VPS infrastructure | `terraform/` (droplet, SSH key, firewall, optional DNS, generates the Ansible inventory) | `terraform plan` |
| 6 | Ansible to install apps and deploy the project | `ansible/` (roles `common`, `docker`, `app`) | `ansible-playbook playbook.yml` |
| + | Bonus: real VPS + domain, YouTube video | DigitalOcean droplet + domain (see section 9) | - |

Everything is automatically checked on every push (see `ci.yml`): unit tests, frontend build, Dockerfile lint,
`docker compose config`, Prometheus rules, `terraform fmt/validate`, `ansible-lint`, and a smoke test that starts
the whole stack and uses it like a real user (register, add task, list, delete, Prometheus targets, Grafana dashboard).

## 2. Repository layout

```
backend/                Express API (+ unit tests in backend/test, health check GET /api/health)
frontend/               React app, served by nginx (which also proxies /api to the backend)
docker-compose.yml      local stack (builds from source)
docker-compose.prod.yml VPS stack (pulls the images built by the pipelines)
monitoring/             Prometheus config + alert rules, Grafana provisioning + dashboard
jenkins/                Jenkins in Docker (with Docker CLI + compose + ssh)
Jenkinsfile.ci / .cd    Jenkins pipelines
.github/workflows/      GitHub Actions: ci.yml, cd.yml
terraform/              DigitalOcean infrastructure
ansible/                server setup + deployment (+ run-ansible.bat/.sh: run Ansible inside Docker)
scripts/smoke-test.sh   end-to-end check of a running stack (local or VPS)
```

## 3. Requirements on your computer

| Tool | Needed for |
|---|---|
| Docker Desktop (or Docker Engine + compose plugin) | everything |
| Git + a GitHub account | repository, GitHub Actions |
| Docker Hub account + access token | storing the images (`Account settings > Personal access tokens`) |
| Terraform >= 1.5 | creating the VPS |
| DigitalOcean account + API token | the VPS (`API > Generate New Token`, read + write) |
| Node.js 22 (optional) | only if you run the app without Docker |

Ansible does **not** need to be installed: `ansible/run-ansible.bat` (Windows) or `ansible/run-ansible.sh` (Linux/macOS)
runs it inside a Docker container.

## 4. Step 1 - Run it locally (Localhost, then Docker Desktop)

The recommended order from the assignment is Localhost > Docker Desktop > VPS.

**a) Docker Desktop (the main way)**

```bash
cp .env.example .env            # Windows PowerShell: Copy-Item .env.example .env
# edit .env: set JWT_SECRET and GRAFANA_ADMIN_PASSWORD (any long random text)
docker compose up -d --build --wait
./scripts/smoke-test.sh         # optional: needs bash (Git Bash / WSL); set GRAFANA_PASSWORD to your .env value
```

| Service | URL |
|---|---|
| App | http://localhost:3000 |
| API health | http://localhost:3000/api/health |
| Grafana | http://localhost:3001 (user `admin`, password = `GRAFANA_ADMIN_PASSWORD`, `admin` if unset) |
| Prometheus | http://localhost:9090 (Status > Targets: all 3 should be UP) |

Stop: `docker compose down` (add `-v` to also delete the data volumes).

**b) Without Docker (optional)**

```bash
# terminal 1 - needs MongoDB on localhost:27017
cd backend && cp .env.example .env && npm ci && npm start
# terminal 2
cd frontend && REACT_APP_API_URL=http://localhost:8000/api npm start     # PowerShell: $env:REACT_APP_API_URL="http://localhost:8000/api"; npm start
```

## 5. Step 2 - GitHub Actions (CI/CD)

1. Create a GitHub repository and push this project to the `main` branch.
2. **Settings > Secrets and variables > Actions > Secrets**, add:

| Secret | Value |
|---|---|
| `DOCKERHUB_USERNAME` | your Docker Hub username |
| `DOCKERHUB_TOKEN` | the Docker Hub access token |
| `VPS_HOST` | VPS IP or domain (after Step 4) |
| `VPS_USER` | `root` |
| `VPS_SSH_KEY` | the **private** key `~/.ssh/todo_vps` (whole file, including the BEGIN/END lines) |

3. **Variables** tab: create `DEPLOY_ENABLED` = `true` once the VPS exists (until then CD only pushes images).
4. What happens on `git push` to `main`: **CI** runs (tests, build, lint, validations, smoke test) and, when it is
   green, **CD** builds and pushes `todo-backend` / `todo-frontend` (tags `latest` and the commit SHA) to Docker Hub,
   then connects to the VPS, pulls, restarts with `--wait`, and checks `http://<VPS_HOST>/api/health`.

## 6. Step 3 - Jenkins

```bash
cd jenkins
docker compose up -d --build
docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword      # first unlock password
```

1. Open http://localhost:8080, paste the password, choose **Install suggested plugins**, create the admin user.
2. **Manage Jenkins > Credentials > (global) > Add credentials**:
   - Kind *Username with password*, ID **`dockerhub-credentials`**: Docker Hub username + access token.
   - Kind *SSH Username with private key*, ID **`vps-ssh-key`**, username `root`: paste the private key `todo_vps` (needed from Step 5).
3. **New Item** > *Pipeline*, name **`todo-ci`** > Pipeline script from SCM > Git > your repository URL, branch `*/main`,
   Script Path **`Jenkinsfile.ci`**. (It polls Git every ~5 minutes; a local Jenkins cannot receive webhooks.)
4. **New Item** > *Pipeline*, name **`todo-cd`**, Script Path **`Jenkinsfile.cd`**. The names must be exactly `todo-ci` / `todo-cd`:
   `todo-cd` starts automatically when `todo-ci` succeeds.
5. Run `todo-cd` once manually (**Build Now**) so Jenkins registers its parameters.
6. **To make Jenkins deploy automatically**, edit `Jenkinsfile.cd` and replace the `defaultValue: 'CHANGE_ME'` of `VPS_HOST`
   with your VPS IP or domain, then commit. Automatic builds cannot ask for parameters and use that default.
   With `CHANGE_ME` the pipeline still builds and pushes the images but prints "Deploy skipped".

> The Jenkins container mounts the host's Docker socket and runs as root. That is acceptable for a course lab, not for production.

## 7. Step 4 - Terraform: create the VPS (DigitalOcean)

```bash
# 1) SSH key pair for the server (no passphrase, the pipelines use it too)
ssh-keygen -t ed25519 -f ~/.ssh/todo_vps -C todo-vps -N ""
#    PowerShell: ssh-keygen -t ed25519 -f $env:USERPROFILE\.ssh\todo_vps -C todo-vps

# 2) API token (never stored in the repo)
export DIGITALOCEAN_TOKEN="dop_v1_xxxxxxxx"        # PowerShell: $env:DIGITALOCEAN_TOKEN="dop_v1_xxxxxxxx"

# 3) create the infrastructure
cd terraform
terraform init
terraform plan
terraform apply
```

Created: 1 droplet (Ubuntu 22.04, 1 vCPU / 2 GB, Singapore, about $12/month billed per second), an SSH key, a cloud firewall
(only 22, 80, 443, 3001 are open) and the file `ansible/inventory.ini` with the new IP. The outputs show the IP, the SSH command and the URLs.

Options (see `terraform/terraform.tfvars.example`):

- `allowed_ssh_cidr = ["YOUR.IP/32"]` limits SSH to your own IP (GitHub Actions then cannot SSH in, so keep the default if you use the GitHub deploy).
- If `terraform apply` says **"SSH Key is already in use on your account"**, set `existing_ssh_key_name = "<name of that key in DigitalOcean>"`.
- `domain = "example.com"` also creates the DNS zone and an A record (see Step 7).

**Delete everything when the exam is over, to stop paying:** `terraform destroy`.

## 8. Step 5 - Ansible: install Docker and deploy the app

```bash
cd ansible
cp secrets.yml.example secrets.yml        # then edit: jwt_secret, grafana_admin_password (openssl rand -hex 32)
# edit group_vars/all.yml: dockerhub_username must be YOUR Docker Hub username
# (Terraform already created inventory.ini; manually: cp inventory.ini.example inventory.ini and put the IP)

# Windows:                                  Linux / macOS / Git Bash / WSL:
run-ansible.bat ansible todo -m ping         ./run-ansible.sh ansible todo -m ping
run-ansible.bat ansible-playbook playbook.yml   ./run-ansible.sh ansible-playbook playbook.yml
```

(With Ansible installed locally you can simply run `ansible todo -m ping` and `ansible-playbook playbook.yml`.)

The playbook runs three roles:

1. `common`: waits for the new server to finish booting (cloud-init), installs base packages, sets the timezone.
2. `docker`: adds Docker's official apt repository and installs Docker Engine + the Compose plugin.
3. `app`: copies `docker-compose.prod.yml` and `monitoring/` to `/opt/todo`, writes the `.env` with the secrets (mode 0600),
   pulls the images, starts the stack with `--wait`, then **checks that the API and Grafana really answer**.

It is safe to run again: it updates the stack to the newest images. The images must already exist on Docker Hub, so run the GitHub
Actions CD (or Jenkins `todo-cd`) at least once before Ansible.

## 9. Step 6 - Check the result, then the domain

```bash
APP_URL=http://<VPS_IP> PROM_URL= GRAFANA_URL=http://<VPS_IP>:3001 GRAFANA_PASSWORD=<your password> ./scripts/smoke-test.sh
```

Open `http://<VPS_IP>` (app) and `http://<VPS_IP>:3001` (Grafana, user `admin`).
Prometheus is deliberately not public; reach it with an SSH tunnel: `ssh -L 9090:127.0.0.1:9090 -i ~/.ssh/todo_vps root@<VPS_IP>`.

**Domain:** create an A record `your-domain -> <VPS_IP>` at your DNS provider (or use `domain = ...` in Terraform and point the
nameservers at `ns1/ns2/ns3.digitalocean.com`). Then set `app_url: "http://your-domain"` in `ansible/group_vars/all.yml`
(used in password-reset e-mails), set the GitHub secret `VPS_HOST` to the domain, and re-run Ansible.
This setup serves plain HTTP; HTTPS is a separate step (reverse proxy with a Let's Encrypt certificate).

## 10. Monitoring

- **Grafana > Dashboards > "Todo App - Hardware & MongoDB"** (provisioned automatically). Hardware: CPU cores/usage, RAM, disk,
  uptime, network, load, disk I/O. Database: MongoDB up/down, connections, memory, operations per second.
- **Prometheus > Status > Targets**: `prometheus`, `node`, `mongodb` must be UP. **Alerts** page: target down, MongoDB down,
  CPU > 85%, RAM > 90%, disk > 85%.
- Known limitation: `node-exporter` runs in a normal (bridge) container so it can start on Docker Desktop too; CPU, RAM, disk and
  load are the real host values, the *network* panel shows the exporter container's interface.

## 11. Troubleshooting

| Symptom | Cause / fix |
|---|---|
| `terraform apply`: *SSH Key is already in use* | set `existing_ssh_key_name` (Step 4) |
| `terraform apply`: *unable to authenticate* | `DIGITALOCEAN_TOKEN` not set in this terminal |
| Ansible: *Permission denied (publickey)* | the private key must be `~/.ssh/todo_vps`; Terraform uploaded the matching `.pub` |
| Ansible: *REMOTE HOST IDENTIFICATION HAS CHANGED* | you rebuilt the server on a reused IP: `ssh-keygen -R <ip>` |
| Ansible: *manifest unknown* when pulling | the images are not on Docker Hub yet: run CD first; check `dockerhub_username` in `group_vars/all.yml` |
| Ansible `app` role: *required variable ... is missing* | `secrets.yml` incomplete |
| GitHub CD: deploy job skipped | repository variable `DEPLOY_ENABLED` is not `true` |
| Jenkins CD says "Deploy skipped" | `VPS_HOST` default is still `CHANGE_ME` (Step 3.6) |
| Jenkins: `docker: permission denied` | Jenkins must run with the compose file in `jenkins/` (root + docker socket) |
| `/api` returns 502 right after a deploy | should not happen (nginx re-resolves the backend); `docker compose logs backend` |
| Container `unhealthy` | `docker compose ps`, `docker compose logs <service>`; the backend is unhealthy while MongoDB is down |

## 12. Security notes

- No secrets in Git: `.env`, `terraform.tfvars`, `*.tfstate`, `ansible/secrets.yml`, `ansible/inventory.ini` are in `.gitignore`.
  Secrets live in GitHub Secrets, Jenkins credentials and the server's `/opt/todo/.env` (mode 0600).
- MongoDB, the backend and Prometheus are not published on the VPS; the firewall only opens 22, 80, 443, 3001.
- The backend container runs as a non-root user; images are pinned to versions; container logs are size-limited.
- Ansible accepts an SSH host key on first contact only and refuses if it changes later.
