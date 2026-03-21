resource "yandex_compute_instance" "backends" {
  name        = "backend-${count.index+1}"
  hostname    = "backend-${count.index+1}"
  platform_id = "standard-v1"
  count = 2
  resources {
    cores         = 2
    memory        = 2
    core_fraction = 20
  }
  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.image_id
    }
  }
  scheduling_policy {
    preemptible = true
  }
  network_interface {
    subnet_id = yandex_vpc_subnet.develop.id
    #security_group_ids = [yandex_vpc_security_group.external.id]
    nat       = true
    ip_address = "10.0.1.2${count.index+1}"
  }
  network_interface {
    subnet_id = yandex_vpc_subnet.iscsi1.id
    nat       = false
    ip_address = "172.16.0.2${count.index+1}"

  }
  network_interface {
    subnet_id = yandex_vpc_subnet.iscsi2.id
    nat       = false
    ip_address = "192.168.0.2${count.index+1}"
  }
  metadata = {
    serial-port-enable = local.serial-port
    ssh-keys           = "fedora:${local.ssh-keys}"
  }

}

