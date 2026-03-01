># Цель домашнего задания:

- развернуть в VirtualBox конфигурацию для общего хранилища с GFS2, используя Terraform для автоматического создания виртуальных машин;
- настроить базовую конфигурацию GFS2 для совместного использования диска между виртуальными машинами.


## Создание инфрастурктуры в Яндекс.Облаке (terraform)

- target - виртуальная машина с iSCSI для предоставления общего диска.
- init-1 и init-2 и init-3 - три виртуальные машины, которые будут использовать общую файловую систему GFS2.

![alt text](images/image-1.png)

## Создание инвентаря и развертывание ПО

```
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
```
## Конфигурация ISCSI
```
- name: Setup target
  shell: |
        targetcli /backstores/block create disk01 /dev/vdb
        targetcli /iscsi create iqn.2026-02.ru.otus:storage.target00
        targetcli /iscsi/iqn.2026-02.ru.otus:storage.target00/tpg1/portals create 0.0.0.0
        targetcli /iscsi/iqn.2026-02.ru.otus:storage.target00/tpg1/luns create /backstores/block/disk01 lun=1
        targetcli /iscsi/iqn.2026-02.ru.otus:storage.target00/tpg1 set attribute authentication=0
        targetcli /iscsi/iqn.2026-02.ru.otus:storage.target00/tpg1/acls create iqn.2026-02.ru.otus:storage.target00:init-1
        targetcli /iscsi/iqn.2026-02.ru.otus:storage.target00/tpg1/acls create iqn.2026-02.ru.otus:storage.target00:init-2
        targetcli /iscsi/iqn.2026-02.ru.otus:storage.target00/tpg1/acls create iqn.2026-02.ru.otus:storage.target00:init-3
        targetcli saveconfig
  when: ansible_hostname == 'target'
  notify:
  - Restart target

- name: Connect iscsi
  shell: |
        iscsiadm -m discovery -t st -p 172.16.0.10
        iscsiadm -m discovery -t st -p 192.168.0.10
        iscsiadm -m node -l -T iqn.2026-02.ru.otus:storage.target00
  when: ansible_hostname is match("init-*")

- name: "Enable and Start ISCSI Service"
  systemd:
    name: "{{ item }}"
    state: started
    enabled: true
  with_items:
    - iscsi
  when: ansible_hostname is match("init-*")

- name: "Enable and Start Multipathd Service"
  systemd:
    name: "{{ item }}"
    state: started
    enabled: true
  with_items:
    - multipathd
  when: ansible_hostname is match("init-*")

```
### Результат на клиентах:
```
[ubuntu@init-1 ~]$ sudo multipath -ll
mpatha (36001405fedea7151f14434d8eb0fee8d) dm-0 LIO-ORG,disk01
size=1.0G features='0' hwhandler='1 alua' wp=rw
|-+- policy='service-time 0' prio=50 status=active
| `- 1:0:0:1 sdb 8:16 active ready running
`-+- policy='service-time 0' prio=50 status=enabled
  `- 0:0:0:1 sda 8:0  active ready running

[ubuntu@init-1 ~]$ sudo lsblk
NAME     MAJ:MIN RM SIZE RO TYPE  MOUNTPOINTS
sda        8:0    0   1G  0 disk  
└─mpatha 253:0    0   1G  0 mpath 
sdb        8:16   0   1G  0 disk  
└─mpatha 253:0    0   1G  0 mpath 
vda      252:0    0  10G  0 disk  
├─vda1   252:1    0   1M  0 part  
└─vda2   252:2    0  10G  0 part  

[ubuntu@init-1 ~]$ sudo fdisk -l
Disk /dev/vda: 10 GiB, 10737418240 bytes, 20971520 sectors
Units: sectors of 1 * 512 = 512 bytes
Sector size (logical/physical): 512 bytes / 4096 bytes
I/O size (minimum/optimal): 4096 bytes / 4096 bytes
Disklabel type: gpt
Disk identifier: E558B6D9-B876-44F1-8FAA-11F8A9D67D8D

Device     Start      End  Sectors Size Type
/dev/vda1   2048     4095     2048   1M BIOS boot
/dev/vda2   4096 20971486 20967391  10G Linux filesystem


Disk /dev/sdb: 1 GiB, 1073741824 bytes, 2097152 sectors
Disk model: disk01          
Units: sectors of 1 * 512 = 512 bytes
Sector size (logical/physical): 512 bytes / 4096 bytes
I/O size (minimum/optimal): 4096 bytes / 4096 bytes


Disk /dev/sda: 1 GiB, 1073741824 bytes, 2097152 sectors
Disk model: disk01          
Units: sectors of 1 * 512 = 512 bytes
Sector size (logical/physical): 512 bytes / 4096 bytes
I/O size (minimum/optimal): 4096 bytes / 4096 bytes


Disk /dev/mapper/mpatha: 1 GiB, 1073741824 bytes, 2097152 sectors
Units: sectors of 1 * 512 = 512 bytes
Sector size (logical/physical): 512 bytes / 4096 bytes
I/O size (minimum/optimal): 4096 bytes / 4096 bytes
```

## Конфигурация Pacemaker Cluster
```
- name: Change password cluster user
  shell: |
     echo {{ pass }} | passwd --stdin hacluster
  when: ansible_hostname is match("init-*")

- name: Configure Pacemaker Cluster
  shell: |
      pcs host auth init-1 init-2 init-3 -u hacluster -p {{ pass }}
      pcs cluster setup pcs_cluster init-1 init-2 init-3 --force
      pcs cluster start --all
      pcs cluster enable --all
      pcs property set stonith-enabled=false
      pcs property set no-quorum-policy=ignore
      pcs resource create dlm systemd:dlm op monitor interval=10s on-fail=ignore clone interleave=true ordered=true
      pcs resource create lvmlockd ocf:heartbeat:lvmlockd op monitor interval=10s on-fail=ignore clone interleave=true ordered=true
      pcs constraint order start dlm-clone then lvmlockd-clone
      sleep 60
      pvcreate /dev/mapper/mpatha
      vgcreate -y --shared cluster_vg /dev/mapper/mpatha
      lvcreate -l 100%FREE -n cluster_lv cluster_vg
      echo 'y' | mkfs.gfs2 -j3 -p lock_dlm -t pcs_cluster:gfs2 /dev/cluster_vg/cluster_lv
      pcs resource create clusterfs Filesystem device="/dev/cluster_vg/cluster_lv" directory="/mnt" fstype="gfs2" "options=noatime" op monitor interval=10s on-fail=ignore clone interleave=true
      pcs constraint order start lvmlockd-clone then clusterfs-clone
      pcs constraint colocation add clusterfs-clone with lvmlockd-clone
  when: ansible_hostname == 'init-1'

- name: Configure Pacemaker Cluster
  shell: |
      lvmdevices --adddev /dev/mapper/mpatha
      lvm pvscan --cache --activate ay
  when: ansible_hostname == 'init-2' or ansible_hostname == 'init-3'
  ```

### Результат:
```
[ubuntu@init-1 ~]$ df -hT
Filesystem                        Type      Size  Used Avail Use% Mounted on
devtmpfs                          devtmpfs  809M     0  809M   0% /dev
tmpfs                             tmpfs     854M   63M  792M   8% /dev/shm
tmpfs                             tmpfs     342M  700K  341M   1% /run
/dev/vda2                         xfs        10G  1.7G  8.3G  17% /
/dev/mapper/cluster_vg-cluster_lv gfs2     1020M   28M  993M   3% /mnt
tmpfs                             tmpfs     171M     0  171M   0% /run/user/1001

[ubuntu@init-1 ~]$ sudo pcs status
Cluster name: pcs_cluster
Cluster Summary:
  * Stack: corosync (Pacemaker is running)
  * Current DC: init-1 (version 2.1.10-2.el9-5693eaeee) - partition with quorum
  * Last updated: Sun Mar  1 07:30:41 2026 on init-1
  * Last change:  Sun Mar  1 07:28:36 2026 by root via root on init-1
  * 3 nodes configured
  * 9 resource instances configured

Node List:
  * Online: [ init-1 init-2 init-3 ]

Full List of Resources:
  * Clone Set: dlm-clone [dlm]:
    * Started: [ init-1 init-2 init-3 ]
  * Clone Set: lvmlockd-clone [lvmlockd]:
    * Started: [ init-1 init-2 init-3 ]
  * Clone Set: clusterfs-clone [clusterfs]:
    * Started: [ init-1 init-2 init-3 ]

Daemon Status:
  corosync: active/enabled
  pacemaker: active/enabled
  pcsd: active/enabled

[ubuntu@init-1 ~]$ sudo touch /mnt/123.txt

[ubuntu@init-1 ~]$ ll /mnt
total 8
-rw-r--r--. 1 root root 0 Mar  1 07:31 123.txt

[ubuntu@init-2 ~]$ ll /mnt
total 8
-rw-r--r--. 1 root root 0 Mar  1 07:31 123.txt

[ubuntu@init-3 ~]$ ll /mnt
total 8
-rw-r--r--. 1 root root 0 Mar  1 07:31 123.txt
```