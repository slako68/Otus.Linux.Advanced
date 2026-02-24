output "info_servers-angies"  {
  value       = [ 
    for i in yandex_compute_instance.angies :
    {
        name  = i.name
        id    = i.id
        fqdn  = i.fqdn
        ip    = i.network_interface[*].nat_ip_address
    }
  ]
  description = "info"
}

output "info_server_balancer" {  
  value = {  
    name = yandex_compute_instance.balancer.name 
    id   = yandex_compute_instance.balancer.id  
    fqdn = yandex_compute_instance.balancer.fqdn
    ip   = yandex_compute_instance.balancer.network_interface[*].nat_ip_address 
  }  
}  

output "info_servers-db"  {
  value       = [ 
    for i in yandex_compute_instance.db :
    {
        name  = i.name
        id    = i.id
        fqdn  = i.fqdn
        ip    = i.network_interface[*].nat_ip_address
    }
  ]
  description = "info"
}