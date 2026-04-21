resource "proxmox_vm_qemu" "testvm" {
 vmid             = 180
 name             = "test"
 target_node      = "pve1"
 agent            = 1
 cpu { cores = 2}
 memory           = 1024
 boot             = "order=scsi0"
 clone            = "Ubuntu-24.04"
 full_clone       = true
 scsihw           = "virtio-scsi-single"
 vm_state         = "running"
 automatic_reboot = true
 
 serial {
   id = 0
 }

 disks {
   scsi {
     scsi0 {
       disk {
         storage = "local"
         size    = "32G"
       }
     }
   }
   ide {
     ide2 {
       cloudinit {
         storage = "local"
       }
     }
   }
 }

 network {
   id     = 0
   bridge = "vmbr0"
   model  = "virtio"
 }
}
