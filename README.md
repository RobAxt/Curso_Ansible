# Vagrant + Ansible Lab  
Guía completa y ayuda memoria del laboratorio realizado con dos máquinas virtuales:  
**ubuntu-ansible (control)** y **ubuntu-target (nodo administrado)**.

---

# 📘 1. Objetivo del entorno

Este laboratorio permite:

- Crear dos máquinas virtuales usando **Vagrant + VirtualBox**
- Utilizar la VM `ubuntu-ansible` como **control node** para ejecutar Ansible
- Administrar `ubuntu-target` mediante SSH interno (red privada Vagrant)
- Practicar playbooks básicos: instalación de paquetes, copy, templates, handlers, variables, inventarios, etc.

---

# 📂 2. Estructura del proyecto

```
VAGRANT-LAB/
│
├── ubuntu-ansible/
│   ├── .vagrant/
│   ├── ansible/
│   │   ├── files/
│   │   │   ├── index.html
│   │   ├── keys/
│   │   ├── templates/
│   │   │   ├── index.html.j2
│   │   ├── inventory_internal
│   │   ├── playbook_nginx.yml
│   │   ├── playbook_nginx_with_handlers.yml
│   │   ├── playbook_target.yml
│   │   ├── playbook_vars.yml
│   ├── provision.sh
│   ├── Vagrantfile
│
└── ubuntu-target/
    ├── .vagrant/
    ├── Vagrantfile
```

---

# 🌐 3. Configuración de red

## ubuntu-ansible (control node)
Usa:

- Interfaz interna tipo **internal network** (`red-interna-1`)
- IP: `192.168.56.1`

## ubuntu-target (nodo objetivo)
Usa:

- Misma red interna `red-interna-1`
- IP: `192.168.56.50`

Ambas máquinas pueden hablarse directamente por IP sin NAT.

---

# 🧰 4. Comandos Vagrant esenciales

## Crear y levantar una VM
```
vagrant up
```

## Ingresar a la VM por SSH
```
vagrant ssh
```

## Ver el estado de las VMs
```
vagrant status
```

## Apagar la VM
```
vagrant halt
```

## Suspender
```
vagrant suspend
```

## Reanudar
```
vagrant resume
```

## Eliminar la VM completamente
```
vagrant destroy -f
```

## Ver listado de boxes descargadas
```
vagrant box list
```

## Eliminar una box
```
vagrant box remove ubuntu/jammy64
```

---

# 🧩 5. Inventarios de Ansible

Archivo: `inventory_internal`

```
[control]
localhost ansible_connection=local

[targets]
192.168.56.50 ansible_user=vagrant ansible_ssh_private_key_file=../keys/id_rsa
```

---

# 🚀 6. Comandos básicos de Ansible

## Probar conexión (ping)
```
ansible -i inventory_internal targets -m ping
```

## Ejecutar un playbook
```
ansible-playbook -i inventory_internal playbook_target.yml
```

---

# 📘 7. Playbook básico (playbook_target.yml)

```yaml
---
- name: Configurar ubuntu-target
  hosts: targets
  become: true

  tasks:
    - name: Actualizar apt
      apt:
        update_cache: yes

    - name: Instalar htop
      apt:
        name: htop
        state: present
```

---

# 📘 8. Playbook para instalar Nginx

`playbook_nginx.yml`

```yaml
---
- name: Instalar Nginx en ubuntu-target
  hosts: targets
  become: true

  tasks:
    - name: Instalar nginx
      apt:
        name: nginx
        state: present
        update_cache: yes

    - name: Copiar página web estática
      copy:
        src: files/index.html
        dest: /var/www/html/index.nginx-debian.html
```

---

# 🔄 9. Uso de Handlers

`playbook_nginx_with_handlers.yml`

```yaml
---
- name: Instalar Nginx con handlers
  hosts: targets
  become: true

  tasks:
    - name: Instalar nginx
      apt:
        name: nginx
        state: present
      notify: Reiniciar nginx

    - name: Aplicar template HTML
      template:
        src: templates/index.html.j2
        dest: /var/www/html/index.nginx-debian.html
      notify: Reiniciar nginx

  handlers:
    - name: Reiniciar nginx
      service:
        name: nginx
        state: restarted
```

---

# 📁 10. Archivos estáticos vs Templates

## Archivos estáticos
Ubicados en:

```
ansible/files/
```

Copiados con:

```yaml
copy:
  src: files/index.html
  dest: /var/www/html/index.html
```

---

## Templates Jinja2
Ubicados en:

```
ansible/templates/
```

Ejemplo con variable:

```
<h1>Hola {{ nombre }}</h1>
```

Copiado con:

```yaml
template:
  src: templates/index.html.j2
  dest: /var/www/html/index.html
```

---

# 🧠 11. Variables en playbooks

`playbook_vars.yml`

```yaml
---
- name: Ejemplo de variables
  hosts: targets
  become: yes

  vars:
    mensaje: "Hola desde variables"

  tasks:
    - name: Crear archivo con mensaje
      copy:
        content: "{{ mensaje }}
"
        dest: /tmp/mensaje.txt
```

---

# 🔧 12. Aprovisionamiento con Shell

Archivo: `provision.sh`

```bash
sudo apt update -y
sudo apt install -y software-properties-common
sudo apt-add-repository --yes --update ppa:ansible/ansible
sudo apt install -y ansible
```

Declarado en Vagrantfile mediante:

```ruby
config.vm.provision "shell", path: "provision.sh"
```

---

# 🧹 13. Limpieza del entorno

Destruir ambas VMs:

```
cd ubuntu-ansible && vagrant destroy -f
cd ../ubuntu-target && vagrant destroy -f
```

---

# 🏁 14. Conclusión

Este laboratorio te permite practicar:

- uso profesional de Vagrant  
- redes internas  
- aprovisionamiento automático  
- inventarios Ansible  
- módulos `apt`, `copy`, `template`, `service`  
- handlers  
- variables  

Ideal para una base sólida en DevOps básico, automatización y configuración declarativa.
