resource "yandex_compute_instance" "frontends" {
  name        = "frontend-${count.index+1}"
  hostname    = "frondend-${count.index+1}"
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
    ip_address = "10.0.1.1${count.index+1}"
  }
  metadata = {
    serial-port-enable = local.serial-port
    ssh-keys           = "fedora:${local.ssh-keys}"
  }

}

