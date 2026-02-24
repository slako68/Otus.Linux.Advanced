># Цель домашнего задания:

- научиться использовать Nginx в качестве балансировщика для веб-приложений;
- получить рабочий пример настройки Nginx с базовой отказоустойчивостью бэкенда;


## Создание инфрастурктуры в Яндекс.Облаке

- balancer - балансировщик на angie
- angie-1 и angie-2 - agine-фронтенд
- db-1 - бэкенд vscoder/webdebugger

![alt text](images/image.png)

## Создание инвентаря и развертывание ПО

```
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
```
## Балансировка

![alt text](images/image-1.png)  ![alt text](images/image-2.png)


## angie.conf балансировщика (балансировка round-robin, если раскомментировать - hash)

```
upstream backend {
	#hash $scheme$request_uri;
	server angie-1.ru-central1.internal;
    server angie-2.ru-central1.internal;
}

server {
	listen 80;
	server_name balancer.ru-central1.internal;
	
	location / {
		proxy_pass http://backend;
	}
}

```
## Оставляем внешний IP только на балансировщике

![alt text](images/image-3.png)