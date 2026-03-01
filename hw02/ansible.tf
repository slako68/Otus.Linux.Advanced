resource "local_file" "hosts" {    
  filename = "hosts"
  depends_on = [resource.yandex_compute_instance.storage,resource.yandex_compute_instance.platform]    
  content = templatefile("${path.module}/hosts.tftpl", {    
    initiators = yandex_compute_instance.platform
    targets    = [yandex_compute_instance.storage]
  })    
}  
 
resource "null_resource" "ansible_provisioning" {  
  depends_on = [resource.yandex_compute_instance.storage]
  provisioner "local-exec" {   
    command = "sleep 120 && ansible-playbook -e pass=${var.pcs_pass} iscsi.yml"   
    working_dir = path.module  
    interpreter = ["bash", "-c"]  
  }  
} 
