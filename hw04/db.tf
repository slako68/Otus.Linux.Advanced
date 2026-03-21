resource "yandex_compute_disk" "volumes" {
  count = 1

  name     = "disk-${count.index}"
  type     = "network-hdd"
  size     = 1
  zone     = "ru-central1-a"

}

resource "yandex_compute_instance" "db" {
    name        = "db"
    hostname    = "db"
    platform_id = "standard-v1"
    resources {
        cores         = 2
        memory        = 2
        core_fraction = 5
    }

    boot_disk {
    initialize_params {
         image_id = data.yandex_compute_image.ubuntu.image_id
        }
    }
    dynamic "secondary_disk" {
        for_each = yandex_compute_disk.volumes.*.id
            content {
                disk_id = secondary_disk.value
    
        }   
    }
    scheduling_policy {
        preemptible = true
    }
  network_interface {
    subnet_id = yandex_vpc_subnet.develop.id
    #security_group_ids = [yandex_vpc_security_group.external.id]
    nat       = true
    ip_address = "10.0.1.30"
  }
    network_interface {
        subnet_id = yandex_vpc_subnet.iscsi1.id
        nat       = false
        ip_address = "172.16.0.30"
    }
    network_interface {
        subnet_id = yandex_vpc_subnet.iscsi2.id
        nat       = false
        ip_address = "192.168.0.30"

    }
    metadata = {
        serial-port-enable = local.serial-port
        ssh-keys           = "fedora:${local.ssh-keys}"
  }
}
