output "info_frontends"  {
  value       = [ 
    for i in yandex_compute_instance.frontends :
    {
        name  = i.name
        id    = i.id
        fqdn  = i.fqdn
        ip    = i.network_interface[*].nat_ip_address
    }
  ]
  description = "info"
}

output "info_backends"  {
  value       = [ 
    for i in yandex_compute_instance.backends :
    {
        name  = i.name
        id    = i.id
        fqdn  = i.fqdn
        ip    = i.network_interface[*].nat_ip_address
    }
  ]
  description = "info"
}

output "info_db" {  
  value = {  
    name = yandex_compute_instance.db.name 
    id   = yandex_compute_instance.db.id  
    fqdn = yandex_compute_instance.db.fqdn
    ip   = yandex_compute_instance.db.network_interface[*].nat_ip_address 
  }  
}  

output "info_balancer" {  
  value = {  
    ip   = yandex_lb_network_load_balancer.lb.listener[*]
  }  
}  
