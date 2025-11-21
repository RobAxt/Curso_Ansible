
# Curso Vagrant + Ansible — Día 2  
Estructura profesional con Roles, Inventarios, Tags e Idempotencia

Este documento resume todo lo realizado en el **Día 2** del curso, incluyendo:

- Creación de una estructura profesional de Ansible basada en **roles**
- Separación de inventarios en **dev** y **prod**
- Uso de **tags** para ejecutar partes del sistema
- Manejo de **handlers** e **idempotencia**
- Criterio para ubicar las **variables** (inventario vs rol)
- Comportamiento de **tags** combinados con entornos (prod/dev)
- Un **prompt técnico** para que otra IA pueda reproducir este día del curso

---

## 1. Estructura final de directorios

Dentro de `ubuntu-ansible/ansible`:

```txt
ansible/
├─ ansible.cfg
├─ inventories/
│  ├─ dev/
│  │  ├─ hosts
│  │  └─ group_vars/
│  │     └─ targets.yml
│  └─ prod/
│     ├─ hosts
│     └─ group_vars/
│        └─ targets.yml
├─ playbooks/
│  └─ site.yml
└─ roles/
   ├─ common/
   │  └─ tasks/main.yml
   ├─ nginx/
   │  ├─ tasks/main.yml
   │  ├─ handlers/main.yml
   │  └─ templates/
   │     ├─ default_site.conf.j2
   │     └─ index.html.j2
   └─ app/
      └─ tasks/main.yml
```

---

## 2. Archivo `ansible.cfg`

### 2.1 Contenido

```ini
[defaults]
inventory = inventories/dev/hosts
roles_path = roles
host_key_checking = False
retry_files_enabled = False
deprecation_warnings = False
```

### 2.2 Explicación línea por línea

#### `[defaults]`
Indica el inicio de la sección de **valores por defecto** de Ansible.  
Todo lo que está debajo de esta línea aplica como configuración global, salvo que sea sobrescrito por parámetros de línea de comandos u otras secciones.

---

#### `inventory = inventories/dev/hosts`
- Define el **inventario por defecto**.
- Es una ruta **relativa** al directorio donde está `ansible.cfg`.
- En este curso:
  - `ansible.cfg` está en `ansible/`
  - El archivo de inventario dev está en `ansible/inventories/dev/hosts`
- Gracias a esto, podemos ejecutar:
  ```bash
  ansible-playbook playbooks/site.yml
  ```
  sin necesidad de pasar `-i inventories/dev/hosts`.

Para usar otro inventario (por ejemplo `prod`), lo sobrescribimos desde CLI:

```bash
ansible-playbook playbooks/site.yml -i inventories/prod/hosts
```

---

#### `roles_path = roles`
- Indica el directorio donde Ansible debe buscar los **roles**.
- También es una ruta relativa a la ubicación de `ansible.cfg`.
- Aquí apunta a:
  ```txt
  ansible/roles/
  ```
- Cuando el playbook dice:

  ```yaml
  roles:
    - nginx
  ```

  Ansible busca el rol en:

  ```txt
  ansible/roles/nginx/tasks/main.yml
  ```

Esto permite que el proyecto sea autocontenido (los roles viven dentro del repo, no en el home del usuario).

---

#### `host_key_checking = False`
- Desactiva la verificación de claves de host SSH.
- En modo “pro” o producción, es preferible dejarla activada (`True`), porque:
  - Protege contra ataques de tipo “man-in-the-middle”.
- En este curso (laboratorio con Vagrant) la desactivamos para:
  - Evitar prompts de confirmación
  - Evitar errores cuando las VMs cambian de clave SSH

En resumen: **ideal para labs**, cuestionable para entornos críticos.

---

#### `retry_files_enabled = False`
- Por defecto, si un `ansible-playbook` falla, Ansible genera un archivo `.retry` con la lista de hosts fallidos.
- Ejemplo: `playbooks/site.retry`.
- Esos archivos permiten relanzar el playbook solo sobre los hosts problemáticos:
  ```bash
  ansible-playbook playbooks/site.yml --limit @playbooks/site.retry
  ```
- En este curso deshabilitamos esta característica porque:
  - Trabajamos con pocos hosts
  - No nos interesa guardar `.retry` en el repo
  - Mantiene el árbol de archivos más limpio

---

#### `deprecation_warnings = False`
- Suprime los avisos de **obsolescencia** (deprecation warnings).
- Esos avisos informan que:
  - Ciertos módulos
  - O ciertas opciones
  - Dejarán de funcionar en futuras versiones
- En un entorno de aprendizaje, estos warnings pueden ensuciar la salida sin aportar demasiado.
- En un entorno empresarial a largo plazo puede ser útil dejarlos activos para ir modernizando código.

---

## 3. Roles implementados

### 3.1 Rol `common`

Ubicación: `roles/common/tasks/main.yml`

Responsabilidades:

- Actualizar la caché de paquetes `apt`
- Instalar utilidades de sistema (por ejemplo `htop`, `git`)

Ejemplo de tareas:

```yaml
---
- name: Actualizar cache de paquetes
  ansible.builtin.apt:
    update_cache: yes
    cache_valid_time: 3600

- name: Instalar paquetes base
  ansible.builtin.apt:
    name:
      - htop
      - git
    state: present
```

Es el rol típico de “cosas que casi todas las máquinas necesitan”.

---

### 3.2 Rol `nginx`

Ubicaciones:

- `roles/nginx/tasks/main.yml`
- `roles/nginx/handlers/main.yml`
- `roles/nginx/templates/default_site.conf.j2`
- `roles/nginx/templates/index.html.j2`
- `roles/nginx/vars/main.yml` (para variables internas del rol, como `nginx_service_name`)

Responsabilidades:

- Instalar el paquete `nginx`.
- Configurar el sitio por defecto usando un template (`default_site.conf.j2`).
- Tocar la directiva `listen` para usar el puerto definido en `nginx_listen_port`.
- Publicar un `index.html` personalizado (HTML simple) con datos del inventario.
- Recargar nginx mediante un handler cuando cambian los templates.

Ejemplo de uso de handler:

```yaml
- name: Configurar sitio por defecto de nginx
  ansible.builtin.template:
    src: default_site.conf.j2
    dest: /etc/nginx/sites-available/default
  notify: Recargar nginx
```

Handler:

```yaml
- name: Recargar nginx
  ansible.builtin.systemd:
    name: "{{ nginx_service_name }}"
    state: reloaded
```

---

### 3.3 Rol `app`

Ubicación: `roles/app/tasks/main.yml`

Responsabilidades:

- Asegurar que `git` esté instalado.
- Clonar o actualizar el repositorio:
  - `https://github.com/NicolasFrance01/UTN-BA-Practica1.git`
- Copiar el contenido de la app a una carpeta pública servida por nginx:
  - `/var/www/html/utn-devops-app`
- Ajustar permisos (`www-data`) de la carpeta publicada.

Ejemplo de tareas:

```yaml
---
- name: Instalar git para desplegar la aplicación
  ansible.builtin.apt:
    name: git
    state: present

- name: Clonar o actualizar repositorio de la app
  ansible.builtin.git:
    repo: "{{ app_repo_url }}"
    dest: "{{ app_repo_checkout_dir }}"
    version: HEAD

- name: Copiar archivos de la app al docroot de nginx
  ansible.builtin.copy:
    src: "{{ app_repo_checkout_dir }}/utn-devops-app/"
    dest: "{{ app_public_root }}/"
    owner: www-data
    group: www-data
    mode: '0755'
    remote_src: true
```

---

## 4. Playbook principal `playbooks/site.yml` y tags

Contenido:

```yaml
---
- name: Configurar ubuntu-target con roles
  hosts: targets
  become: true

  roles:
    - role: common
      tags:
        - infra
        - common

    - role: nginx
      tags:
        - infra
        - nginx
        - web

    - role: app
      tags:
        - app
        - deploy
```

### 4.1 Explicación de tags

- `infra`: agrupa roles de infraestructura (common, nginx).
- `nginx`: apunta específicamente al rol de nginx.
- `web`: pensado para agrupar todo lo relacionado a la capa web (en el futuro podría incluir más roles).
- `app`: despliegue de la aplicación.
- `deploy`: etiqueta conceptual para pasos de despliegue de código.

Ejemplos:

```bash
# Ejecutar todo (dev por defecto)
ansible-playbook playbooks/site.yml

# Ejecutar solo nginx (capa web, sin tocar app ni common)
ansible-playbook playbooks/site.yml --tags nginx

# Ejecutar solo el despliegue de la aplicación
ansible-playbook playbooks/site.yml --tags app

# Ejecutar todo excepto app
ansible-playbook playbooks/site.yml --skip-tags app
```

---

## 5. Inventarios: dev y prod

### 5.1 Inventario dev

`inventories/dev/hosts`:

```ini
[targets]
ubuntu-target ansible_host=192.168.56.50 ansible_user=vagrant ansible_ssh_private_key_file=/vagrant/ansible/keys/ubuntu-target_key
```

`inventories/dev/group_vars/targets.yml`:

```yaml
---
mensaje_personalizado: "Esta es una página servida por nginx usando roles de Ansible (entorno dev)"
nginx_listen_port: 8080

app_repo_url: "https://github.com/NicolasFrance01/UTN-BA-Practica1.git"
app_repo_checkout_dir: "/opt/utn-devops-app-repo"
app_public_root: "/var/www/html/utn-devops-app"
```

Características:

- Puerto de nginx: **8080**
- Mensaje informal / de laboratorio
- Nombre lógico del host: `ubuntu-target`

---

### 5.2 Inventario prod

`inventories/prod/hosts`:

```ini
[targets]
ubuntu-target-prod ansible_host=192.168.56.50 ansible_user=vagrant ansible_ssh_private_key_file=/vagrant/ansible/keys/ubuntu-target_key
```

`inventories/prod/group_vars/targets.yml`:

```yaml
---
mensaje_personalizado: "Esta es la versión PRODUCTIVA del sitio servida por nginx usando roles de Ansible"
nginx_listen_port: 80

app_repo_url: "https://github.com/NicolasFrance01/UTN-BA-Practica1.git"
app_repo_checkout_dir: "/opt/utn-devops-app-repo"
app_public_root: "/var/www/html/utn-devops-app"
```

Características:

- Puerto de nginx: **80**
- Mensaje más formal
- Nombre lógico del host: `ubuntu-target-prod`

---

### 5.3 Ejecución por entorno

DEV (usa `ansible.cfg` → inventario dev):

```bash
ansible-playbook playbooks/site.yml
```

PROD (sobrescribe inventario por CLI):

```bash
ansible-playbook playbooks/site.yml -i inventories/prod/hosts
```

---

## 6. Variables: inventario vs rol  
### Por qué `mensaje_personalizado` NO va dentro del rol `nginx`

Este punto fue clave en la discusión del curso.

### 6.1 Dos “mundos” de variables

En Ansible hay dos lugares típicos donde definir variables:

1. **Inventario (`group_vars`, `host_vars`)**  
   - Describe el **entorno** (dev, prod, staging, etc.)
   - Cosas que cambian según el contexto del despliegue:
     - puertos
     - URLs de repositorios
     - mensajes visibles para el usuario
     - rutas específicas de ese ambiente

2. **Rol (`roles/xxx/vars/main.yml` o `roles/xxx/defaults/main.yml`)**  
   - Describe la **lógica interna del rol**.
   - Cosas que casi nunca cambian:
     - nombre del servicio systemd (`nginx`)
     - paths estándar en la distro (`/etc/nginx`)
     - flags internos del rol
   - En particular, `vars/main.yml` tiene una prioridad muy alta (pisa casi todo).

---

### 6.2 `mensaje_personalizado` pertenece al ENTORNO

La variable:

```yaml
mensaje_personalizado: "Esta es una página servida por nginx usando roles de Ansible (entorno dev)"
```

Claramente depende del **entorno**:

- En dev: mensaje informal, de prueba.
- En prod: mensaje formal o institucional.
- En staging: mensaje interno, etc.

Por eso se definió en:

```txt
inventories/dev/group_vars/targets.yml
inventories/prod/group_vars/targets.yml
```

y no dentro del rol `nginx`.

Ventajas de ponerla en `group_vars`:

- Podés cambiar el mensaje **por entorno**, sin tocar el rol.
- El mismo rol funciona igual en dev, prod, lab, etc.
- El rol se vuelve **reutilizable**, no “atado” a un mensaje específico.

---

### 6.3 ¿Qué pasaría si la definiéramos dentro del rol `nginx`?

Si pusiéramos:

`roles/nginx/vars/main.yml`:

```yaml
mensaje_personalizado: "Mensaje fijo dentro del rol nginx"
```

Consecuencias:

1. Esa variable tendrá **más prioridad** que lo definido en `group_vars`.
2. Aunque el inventario diga otra cosa, **ganará siempre la del rol**.
3. Cambiar el mensaje para dev/prod obligaría a **editar el rol**, lo cual rompe la idea de:
   > “El rol es genérico, el inventario define el entorno.”

Por eso en práctica profesional se evita poner variables de entorno dentro de `roles/xxx/vars/main.yml`, y ese archivo suele reservarse para valores muy internos del rol.

---

### 6.4 Ejemplo de variable “sí propia del rol”: `nginx_service_name`

En cambio, una variable como:

```yaml
nginx_service_name: "nginx"
```

sí tiene sentido estar en `roles/nginx/vars/main.yml`, porque:

- El servicio se llama siempre `nginx`, independientemente del entorno.
- Es parte de la lógica interna del rol.
- Es muy raro que cambie de nombre.
- Si alguna vez se cambia, seguramente implica modificar el rol en sí.

En el handler:

```yaml
- name: Recargar nginx
  ansible.builtin.systemd:
    name: "{{ nginx_service_name }}"
    state: reloaded
```

Esta variable no depende de dev/prod, sino del diseño del rol.

---

### 6.5 Regla práctica que salió de la charla

- **Variables de entorno (puerto, URL, mensajes, rutas específicas)**  
  → van a `group_vars` / inventario.

- **Variables internas del rol (nombre de servicio, paths estándar)**  
  → van a `roles/xxx/vars` o `roles/xxx/defaults`.

---

## 7. Tabla de prioridad de variables de Ansible (simplificada)

De mayor a menor prioridad (lo que está más arriba pisa a lo de abajo):

| Nivel | Tipo | Notas |
|------|------|-------|
| 1 | `-e VAR=valor` | CLI, siempre gana |
| 2 | `roles/ROL/vars/main.yml` | Variables internas de rol, muy fuertes |
| 3 | `vars` en el playbook | Definidas dentro del play |
| 4 | `host_vars/HOST.yml` | Específico por host |
| 5 | `group_vars/GRUPO.yml` | Por grupo / entorno |
| 6 | `roles/ROL/defaults/main.yml` | Valores por defecto del rol, lo más débil |

Esto explica por qué **no** conviene poner parámetros de entorno en `roles/ROL/vars/main.yml`.

---

## 8. Idempotencia

En el template HTML `index.html.j2` se había incluido inicialmente:

```jinja
<p>Fecha y hora de creación: {{ ansible_date_time.date }} {{ ansible_date_time.time }}</p>
```

Problema:

- `ansible_date_time` cambia en cada ejecución.
- El archivo generado es distinto cada vez.
- Por lo tanto, la task `template` siempre resulta en `changed`.
- Eso dispara el handler de nginx en cada corrida.

Solución:

- Comentar la línea con sintaxis de Jinja2:

```jinja
{# <p>Fecha y hora de creación: {{ ansible_date_time.date }} {{ ansible_date_time.time }}</p> #}
```

- Al estar dentro de `{# ... #}`, **no aparece en el HTML final**.
- El template generado es estable.
- Resultado:

  - Primera ejecución → `changed` (se aplica el template).
  - Segunda ejecución → `ok`, `changed=0` (estado ya deseado).

Conclusión del Día 2: **idempotencia lograda**.

---

## 9. Mezcla de tags con entorno prod

Durante el curso jugamos con comandos del estilo:

```bash
ansible-playbook playbooks/site.yml --tags nginx -i inventories/prod/hosts
```

Este comando combina tres ideas:

1. **Selección de entorno:**
   - `-i inventories/prod/hosts`  
     → usamos el inventario de producción (puerto 80, mensaje formal, nombre lógico `ubuntu-target-prod`).

2. **Selección de parte del sistema a tocar:**
   - `--tags nginx`  
     → ejecuta solo el rol etiquetado con `nginx` (en nuestro caso, el rol `nginx` completo).

3. **Reutilización del mismo código:**
   - Los roles `common`, `nginx`, `app` son exactamente los mismos que en dev.
   - Lo que cambia es:
     - el inventario
     - las variables (`nginx_listen_port`, `mensaje_personalizado`, etc.)
     - los tags que decidimos aplicar.

Ejemplos discutidos:

- Reconfigurar solo nginx en prod:

  ```bash
  ansible-playbook playbooks/site.yml --tags nginx -i inventories/prod/hosts
  ```

- Redeploy únicamente de la app en prod:

  ```bash
  ansible-playbook playbooks/site.yml --tags app -i inventories/prod/hosts
  ```

- Aplicar solo infraestructura (common + nginx) en prod:

  ```bash
  ansible-playbook playbooks/site.yml --tags infra -i inventories/prod/hosts
  ```

Idea central que quedó:

> **El inventario elige el “dónde” y el “con qué parámetros”.  
> Los tags eligen el “qué parte del sistema” se toca.  
> Los roles contienen el “cómo” se hace.**

---

## 10. Prompt técnico para reproducir el Día 2 en otra IA

**Prompt:**

Quiero reproducir un entorno de Vagrant con dos máquinas: `ubuntu-ansible` (controlador) y `ubuntu-target` (objetivo). Dentro del directorio `ubuntu-ansible/ansible` necesito generar una estructura profesional de Ansible con roles (`common`, `nginx`, `app`) e inventarios separados (`dev` y `prod`). El rol `nginx` debe instalar nginx, configurar un sitio usando templates Jinja2 y permitir cambiar el puerto mediante la variable `nginx_listen_port`. El rol `nginx` también debe exponer un `index.html` generado desde una plantilla utilizando una variable `mensaje_personalizado` definida en `group_vars` (no dentro del rol), y manejar un handler que recargue el servicio (`state: reloaded`). El rol `app` debe clonar el repositorio https://github.com/NicolasFrance01/UTN-BA-Practica1.git en un directorio interno (ej. `/opt/utn-devops-app-repo`) y publicar el contenido bajo `/var/www/html/utn-devops-app` con permisos de `www-data`. Debo incluir tags para ejecutar roles por separado (`infra`, `nginx`, `web`, `app`, `deploy`). El inventario `dev` debe usar el puerto 8080 y `prod` el puerto 80, cada uno con mensajes distintos (`mensaje_personalizado`). Todo debe ser idempotente, evitando variables dinámicas como `ansible_date_time` en templates finales, y usando handlers para recargar nginx solo cuando cambian los archivos de configuración. Genera todos los archivos necesarios: ansible.cfg (con explicación de cada línea), playbooks/site.yml con tags, inventarios dev/prod, roles completos y templates.

---

Fin del **Día 2** 🎉  
El proyecto ya se parece mucho a algo que podrías usar como base en un entorno real (o como material de cátedra).