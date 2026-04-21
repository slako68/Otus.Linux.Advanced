># Цель домашнего задания:

- научиться писать Terraform-скрипты для развёртывания виртуальных машин в Proxmox;


## Описание домашнего задания:

- Настройте подключение Terraform к Proxmox.
- Напишите скрипт для развёртывания хотя бы одной виртуальной машины.
- Укажите параметры ВМ: имя, CPU, RAM, диск, сеть.
- Запустите terraform apply и проверьте, что ВМ создана.

## Создаем инфраструктуру

```bash
Vagrant.configure("2") do |config|
    config.vm.define "pve1" do |node|
        node.vm.box = "generic/debian11"
        node.vm.hostname = "pve1"
        node.vm.network "private_network", ip: "192.168.122.101"
        node.vm.network "forwarded_port", guest: 80, host: "8080"
        node.vm.synced_folder ".", "/vagrant"
        node.vm.provider :libvirt do |libvirt|
            libvirt.cpus = "2"
            libvirt.memory = "2048"
        end
    end
    config.vm.define "pve2" do |node|
        node.vm.box = "generic/debian11"
        node.vm.hostname = "pve2"
        node.vm.network "private_network", ip: "192.168.122.102"
        node.vm.network "forwarded_port", guest: 80, host: "8080"
        node.vm.synced_folder ".", "/vagrant"
        node.vm.provider :libvirt do |libvirt|
            libvirt.cpus = "2"
            libvirt.memory = "2048"
        end
    end
    config.vm.define "pve-nfs" do |node|
        node.vm.box = "generic/debian11"
        node.vm.hostname = "pve-nfs"
        node.vm.network "private_network", ip: "192.168.122.103"
        node.vm.network "forwarded_port", guest: 80, host: "8080"
        node.vm.synced_folder ".", "/vagrant"
        node.vm.provider :libvirt do |libvirt|
            libvirt.cpus = "2"
            libvirt.memory = "2048"
            libvirt.storage :file, :size => '10G'
        end
    end
    config.vm.provision "shell", run: "always", inline: <<-SHELL
        mkdir -p ~root/.ssh
        cp ~vagrant/.ssh/auth* ~root/.ssh
    SHELL
    config.vm.provision "ansible" do |ansible|
        ansible.playbook = "provision.yml"
    end    
end
```

## Создание ВМ (terraform)

```bash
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
```

## Миграция ВМ на другие хост и хранилище

![alt text](image-1.png)