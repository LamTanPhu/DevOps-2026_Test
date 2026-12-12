variable "prefix" {
  description = "Name prefix for all resources"
  type        = string
  default     = "todo"
}

variable "region" {
  description = "DigitalOcean region. sgp1 = Singapore (closest to Vietnam)."
  type        = string
  default     = "sgp1"
}

variable "size" {
  description = "Droplet size. s-1vcpu-2gb = 1 vCPU / 2 GB RAM (about $12/month, billed per second). 2 GB is the practical minimum for the app + Mongo + Prometheus + Grafana."
  type        = string
  default     = "s-1vcpu-2gb"
}

variable "image" {
  description = "OS image. The Ansible roles are written for Ubuntu."
  type        = string
  default     = "ubuntu-22-04-x64"
}

variable "ssh_public_key_path" {
  description = "Path to your SSH PUBLIC key (the matching private key is used by Ansible and the pipelines)"
  type        = string
  default     = "~/.ssh/todo_vps.pub"
}

variable "existing_ssh_key_name" {
  description = "Only if DigitalOcean already has this public key in your account (it refuses duplicates with 'SSH Key is already in use'): the NAME of that key. Leave empty to upload the key from ssh_public_key_path."
  type        = string
  default     = ""
}

variable "allowed_ssh_cidr" {
  description = "Who may reach SSH (port 22). Use your own IP for better security, e.g. [\"203.0.113.5/32\"]. The default allows everyone (needed if GitHub Actions / Jenkins must SSH in from changing IPs)."
  type        = list(string)
  default     = ["0.0.0.0/0", "::/0"]
}

variable "grafana_allowed_cidr" {
  description = "Who may open Grafana (port 3001). Default: everyone (it is protected by the admin password)."
  type        = list(string)
  default     = ["0.0.0.0/0", "::/0"]
}

variable "domain" {
  description = "OPTIONAL. Your domain, e.g. example.com. When set, Terraform creates the DNS zone + an A record pointing to the droplet in DigitalOcean DNS. You must then set your registrar's nameservers to ns1/ns2/ns3.digitalocean.com. If your DNS lives elsewhere, leave this empty and add the A record by hand."
  type        = string
  default     = ""
}

variable "dns_record_name" {
  description = "Name of the A record inside var.domain. \"@\" = the bare domain, \"todo\" = todo.example.com."
  type        = string
  default     = "@"
}
