# Laboratorio Linux: gestión de configuración con Ansible

**Objetivo:** desplegar configuración de forma consistente en dos nodos Linux por SSH, demostrar idempotencia y corregir una desviación de configuración. No se administra el host Windows ni se necesita una VM adicional.

## Arquitectura

```mermaid
flowchart LR
  I[Inicialización de claves de laboratorio] --> C[Controlador Ansible]
  I --> A[web1 / SSH]
  I --> B[web2 / SSH]
  C -->|SSH autentificado| A
  C -->|SSH autentificado| B
  C -->|HTTP interno para pruebas| A
  C -->|HTTP interno para pruebas| B
```

- Dos contenedores Linux, inventario de grupo `web`, un rol reutilizable y una plantilla Jinja2 determinista.
- Ansible Core 2.20.10 sobre Python 3.12, imagen base con etiqueta explícita (no digest), paquetes apt y dependencias transitivas no fijados. [Versión en PyPI](https://pypi.org/project/ansible-core/2.20.10/).
- SSH con claves generadas exclusivamente para este proyecto y verificación estricta de claves de host. El controlador y cada nodo reciben su propio volumen de identidades. Los nodos no reciben la clave privada del controlador.
- Sin puertos publicados, red interna, sin socket Docker montado, sin privilegios elevados en las tareas Ansible. El daemon SSH del contenedor necesita root; HTTP se ejecuta como usuario `lab`.
- El servidor Python HTTP es solo una sonda de contenido local, no un servicio de producción. No se gestiona systemd ni se simula una máquina completa.

## Requisitos y ejecución

Docker Desktop iniciado con contenedores Linux y Docker Compose. Desde la raíz del repositorio:

```powershell
cd projects/ansible-lab
docker compose config --quiet
docker compose --profile tools build
docker compose up -d web1 web2
docker compose run --rm controller ansible web -m ansible.builtin.ping
docker compose run --rm controller ansible-playbook site.yml
docker compose run --rm controller ansible-playbook site.yml
```

La primera ejecución crea el contenido y la segunda debe informar `changed=0` en los dos nodos. Los tiempos pueden variar.

## Prueba de drift y recuperación

```powershell
docker compose run --rm controller sh tests/smoke.sh
```

La prueba verifica sintaxis, conexión a ambos nodos, HTTP 200 y contenido específico de cada nodo, segunda ejecución sin cambios, desviación deliberada solo de `web1`, modo `--check --diff` sin escritura, recuperación del contenido y nueva ejecución sin cambios. No toca archivos fuera de los contenedores. El workflow [Ansible lab integration](https://github.com/jorgeperezmateo/jorgeperezmateo/actions/workflows/ansible-lab.yml) corre en un runner Linux desechable.

## Utilización de recursos y parada

```powershell
docker compose down
```

Detiene los nodos y conserva únicamente los volúmenes de identidades SSH del laboratorio. El contenido web vive en contenedores desechables y se recrea con Ansible. Si quieres reinicializar las identidades y eliminar los tres volúmenes exclusivos de este proyecto, verifica primero que estás dentro de `projects/ansible-lab` y ejecuta `docker compose down --volumes`. No usar ese comando sobre otros proyectos. Finaliza Docker Desktop si no lo necesitas.

## Estado de validación

El workflow automatiza las pruebas anteriores. No se declara una ejecución local en el equipo del autor hasta contar con evidencias. No se publican claves, inventarios reales, credenciales ni datos de empresas. La gestión de servidores reales exige controles adicionales y autorización independiente.
