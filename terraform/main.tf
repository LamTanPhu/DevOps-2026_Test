terraform {
  required_version = ">= 1.5.0"

  required_providers {
    digitalocean = {
      source  = "digitalocean/digitalocean"
      version = "~> 2.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

# Authentication: the provider reads the API token from the environment
# variable DIGITALOCEAN_TOKEN, so no secret is ever stored in this repo.
provider "digitalocean" {}

# ---------------------------------------------------------------- SSH key
# Either upload your public key, or reuse one that already exists in the account.
data "digitalocean_ssh_key" "existing" {
  count = var.existing_ssh_key_name != "" ? 1 : 0
  name  = var.existing_ssh_key_name
}

resource "digitalocean_ssh_key" "todo" {
  count      = var.existing_ssh_key_name == "" ? 1 : 0
  name       = "${var.prefix}-key"
  public_key = file(pathexpand(var.ssh_public_key_path))
}

locals {
  ssh_key_fingerprint = var.existing_ssh_key_name != "" ? data.digitalocean_ssh_key.existing[0].fingerprint : digitalocean_ssh_key.todo[0].fingerprint
}

# ---------------------------------------------------------------- Server
resource "digitalocean_droplet" "vps" {
  name       = "${var.prefix}-vps"
  region     = var.region
  size       = var.size
  image      = var.image
  ssh_keys   = [local.ssh_key_fingerprint]
  monitoring = true # free DigitalOcean agent: CPU/RAM/disk graphs in the DO dashboard
  tags       = [var.prefix]
}

# ---------------------------------------------------------------- Firewall
# Only SSH, the web app (80/443) and Grafana (3001) are reachable from the internet.
# MongoDB, Prometheus, the exporters and the backend are NOT published.
resource "digitalocean_firewall" "fw" {
  name        = "${var.prefix}-fw"
  droplet_ids = [digitalocean_droplet.vps.id]

  inbound_rule {
    protocol         = "tcp"
    port_range       = "22"
    source_addresses = var.allowed_ssh_cidr
  }

  inbound_rule {
    protocol         = "tcp"
    port_range       = "80"
    source_addresses = ["0.0.0.0/0", "::/0"]
  }

  inbound_rule {
    protocol         = "tcp"
    port_range       = "443"
    source_addresses = ["0.0.0.0/0", "::/0"]
  }

  inbound_rule {
    protocol         = "tcp"
    port_range       = "3001"
    source_addresses = var.grafana_allowed_cidr
  }

  outbound_rule {
    protocol              = "tcp"
    port_range            = "1-65535"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }

  outbound_rule {
    protocol              = "udp"
    port_range            = "1-65535"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }

  outbound_rule {
    protocol              = "icmp"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }
}

# ---------------------------------------------------------------- DNS (optional)
resource "digitalocean_domain" "main" {
  count = var.domain != "" ? 1 : 0
  name  = var.domain
}

resource "digitalocean_record" "app" {
  count  = var.domain != "" ? 1 : 0
  domain = digitalocean_domain.main[0].id
  type   = "A"
  name   = var.dns_record_name
  value  = digitalocean_droplet.vps.ipv4_address
  ttl    = 300
}

# ---------------------------------------------------------------- Ansible inventory
# Writes ../ansible/inventory.ini so Ansible knows the new server's IP
resource "local_file" "ansible_inventory" {
  filename        = "${path.module}/../ansible/inventory.ini"
  file_permission = "0644"
  content = templatefile("${path.module}/inventory.tftpl", {
    ip   = digitalocean_droplet.vps.ipv4_address
    user = "root"
  })
}
