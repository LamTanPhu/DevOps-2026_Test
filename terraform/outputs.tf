output "public_ip" {
  description = "Public IP of the VPS"
  value       = digitalocean_droplet.vps.ipv4_address
}

output "ssh_command" {
  description = "Command to log in to the VPS"
  value       = "ssh -i ~/.ssh/todo_vps root@${digitalocean_droplet.vps.ipv4_address}"
}

output "app_url" {
  description = "Where the app answers once Ansible has deployed it"
  value       = "http://${digitalocean_droplet.vps.ipv4_address}"
}

output "grafana_url" {
  description = "Grafana dashboards (user: admin)"
  value       = "http://${digitalocean_droplet.vps.ipv4_address}:3001"
}

output "domain_record" {
  description = "DNS record created by Terraform (empty if var.domain is not set)"
  value       = var.domain != "" ? "${var.dns_record_name == "@" ? "" : "${var.dns_record_name}."}${var.domain} -> ${digitalocean_droplet.vps.ipv4_address}" : "not managed by Terraform"
}

output "next_step" {
  description = "What to do now"
  value       = "Wait ~1 minute for the droplet to boot, then run Ansible (see README: 'Step 3 - Ansible')."
}
