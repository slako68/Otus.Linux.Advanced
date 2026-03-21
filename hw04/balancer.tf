resource "yandex_lb_target_group" "frontends" {
  name      = "frontends"
  target {
    subnet_id = yandex_vpc_subnet.develop.id
    address   = "10.0.1.11"
  }
  target {
    subnet_id = yandex_vpc_subnet.develop.id
    address   = "10.0.1.12"
  }
}

resource "yandex_lb_network_load_balancer" "lb" {
  name = "balancer"
  listener {
    name = "frontends"
    port = 80
    external_address_spec {
      ip_version = "ipv4"
    }
  }
  attached_target_group {
    target_group_id = yandex_lb_target_group.frontends.id
    healthcheck {
      name = "check"
      http_options {
        port = 80
        path = "/"
      }
    }
  }
}
