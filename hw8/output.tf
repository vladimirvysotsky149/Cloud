output "website_url" {
  description = "URL сайта"
  value       = "http://${yandex_compute_instance.this.network_interface.0.nat_ip_address}"
}

output "ssh_connection" {
  description = "Команда для подключения по SSH"
  value       = "ssh ubuntu@${yandex_compute_instance.this.network_interface.0.nat_ip_address} -i ~/.ssh/id_rsa"
}