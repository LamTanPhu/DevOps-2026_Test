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
  description = "Droplet size. s-1vcpu-2gb = 1 vCPU / 2 GB RAM (about $12/month, billed per second)."
  type        = string
  default     = "s-1vcpu-2gb"
}

variable "ssh_public_key_path" {
  description = "Path to your SSH PUBLIC key"
  type        = string
  default     = "~/.ssh/todo_vps.pub"
}

variable "allowed_ssh_cidr" {
  description = "Who may reach SSH (port 22). Use your own IP, e.g. [\"203.0.113.5/32\"], for better security."
  type        = list(string)
  default     = ["0.0.0.0/0", "::/0"]
}
