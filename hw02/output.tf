output "info_servers-initiators"  {
  value       = [ 
    for i in yandex_compute_instance.platform :
    {
        name  = i.name
        id    = i.id
        fqdn  = i.fqdn
        ip    = i.network_interface[*].nat_ip_address
    }
  ]
  description = "info"
}

output "info_server_target" {  
  value = {  
    name = yandex_compute_instance.storage.name 
    id   = yandex_compute_instance.storage.id  
    fqdn = yandex_compute_instance.storage.fqdn
    ip   = yandex_compute_instance.storage.network_interface[*].nat_ip_address 
  }  
}  
