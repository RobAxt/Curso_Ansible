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

# ✅ PROMPT TÉCNICO PARA OTRA IA (DÍA 1 DEL CURSO)

Necesito que me guíes paso a paso para construir desde cero un laboratorio de Vagrant y Ansible compuesto por dos máquinas virtuales Ubuntu. La primera máquina debe llamarse "ubuntu-ansible" y funcionará como nodo de control donde se instalará Ansible. La segunda máquina debe llamarse "ubuntu-target" y será el nodo administrado por Ansible. Ambas máquinas deben crearse con Vagrant utilizando el box oficial "ubuntu/jammy64" y el proveedor VirtualBox. Quiero que configures una red interna de VirtualBox, llamada exactamente "red-interna-1", y que asignes la IP 192.168.56.1 a ubuntu-ansible y la IP 192.168.56.50 a ubuntu-target, sin utilizar adaptadores NAT para conexión entre ellas. Explicame cómo estructurar el proyecto en directorios, colocando un Vagrantfile para ubuntu-ansible con un script de aprovisionamiento shell que instale Ansible dentro de la máquina, y otro Vagrantfile para ubuntu-target. Enséñame cómo generar una clave SSH dentro de la máquina ubuntu-ansible y cómo copiar su clave pública hacia ubuntu-target para permitir conexiones SSH sin contraseña. Luego indícame cómo construir un directorio ansible/ dentro de ubuntu-ansible que contenga un archivo de inventario que apunte a ubuntu-target con ansible_user=vagrant y ansible_ssh_private_key_file apuntando a la clave generada. Guiame para ejecutar un módulo simple como "ansible -m ping" y luego construir playbooks básicos: uno que instale paquetes usando el módulo apt, otro que copie un archivo estático desde una carpeta files/, otro que aplique una plantilla Jinja2 desde una carpeta templates/ y otro que implemente un handler para reiniciar nginx únicamente cuando cambie un archivo. Dame ejemplos de playbooks completos, explícame la sintaxis YAML, cómo se escribe la sección tasks, cómo se define un handler, cómo se usa notify, cómo se ejecuta un playbook con ansible-playbook y cómo verificar cambios en nginx. Finalmente, explícame la estructura mínima de un proyecto Ansible inicial, con carpetas files/, templates/, keys/, un archivo de inventario y varios playbooks, para que el laboratorio quede organizado técnicamente.
