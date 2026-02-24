resource "local_file" "hosts" {    
  filename = "hosts"
  depends_on = [resource.yandex_compute_instance.balancer,resource.yandex_compute_instance.angies]    
  content = templatefile("${path.module}/hosts.tftpl", {    
    angies = yandex_compute_instance.angies
    balancers = [yandex_compute_instance.balancer]
    dbs = yandex_compute_instance.db
  })    
}  
 
resource "null_resource" "ansible_provisioning" {  
  depends_on = [resource.yandex_compute_instance.balancer,resource.yandex_compute_instance.angies]  
  provisioner "local-exec" {  
    command = "sleep 120 && ansible-playbook provision.yml"   
    working_dir = path.module  
    interpreter = ["bash", "-c"]  
  }  
} 
