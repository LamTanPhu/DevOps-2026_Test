output "public_ip" {
  description = "Public IP of the VPS"
  value       = digitalocean_droplet.vps.ipv4_address
}

output "ssh_command" {
  description = "Command to log in to the VPS"
  value       = "ssh -i ~/.ssh/todo_vps root@${digitalocean_droplet.vps.ipv4_address}"
}

output "app_url" {
  value = "http://${digitalocean_droplet.vps.ipv4_address}"
}

output "grafana_url" {
  value = "http://${digitalocean_droplet.vps.ipv4_address}:3001"
}
