resource "local_file" "hosts" {    
  filename = "hosts"
  depends_on = [resource.yandex_compute_instance.db,resource.yandex_compute_instance.frontends,resource.yandex_compute_instance.backends]    
  content = templatefile("${path.module}/hosts.tftpl", {    
    frontends = yandex_compute_instance.frontends
    backends = yandex_compute_instance.backends
    dbs = [yandex_compute_instance.db]
  })    
}  
 
resource "null_resource" "ansible_provisioning" {  
  depends_on = [resource.yandex_compute_instance.db,resource.yandex_compute_instance.frontends,resource.yandex_compute_instance.backends]    
  provisioner "local-exec" {   
    command = "sleep 120 && ansible-playbook -e pass=${var.pcs_pass} provision.yml"   
    working_dir = path.module  
    interpreter = ["bash", "-c"]  
  }  
} 
