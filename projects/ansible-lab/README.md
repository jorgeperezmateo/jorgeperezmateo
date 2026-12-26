# Laboratorio Linux: gestión de configuración con Ansible

[English version](README.en.md)

## Ficha técnica para administración de sistemas

**Objetivo.** Gestionar de forma consistente dos nodos Linux mediante Ansible y comprobar la recuperación tras una desviación.

**Arquitectura e implementación.** Controlador y dos contenedores Linux, inventario SSH, rol reutilizable y plantilla Jinja2, red interna y verificación estricta de claves de host.

**Diagnóstico.** Un fallo de inicialización por CRLF se resolvió acotando las reglas LF al proyecto y normalizando texto al construir; CI incorpora regresión CRLF. También se induce y corrige una desviación de configuración.

**Validación.** Dos nodos con HTTP 200, detección de deriva sin escritura y última ejecución `changed=0`. [Resultados](#estado-de-validación).

**Seguridad, reproducción y límites.** Identidades de laboratorio separadas, sin puertos publicados, sin socket Docker montado. Los comandos de Compose están más abajo. No cubre systemd, hardening integral ni servidores de producción.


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

Validado el 21/12/2026 en Docker Desktop sobre Windows y mediante GitHub Actions en Linux. Resultados de la prueba manual observada en los dos contenedores desechables:

| Comprobación | Resultado |
| --- | --- |
| Construcción y arranque | Inicializador finalizó con código 0; ambos nodos quedaron saludables. |
| Conectividad SSH | `ansible.builtin.ping` devolvió SUCCESS y pong en los dos nodos. |
| Configuración convergente | Dos tareas correctas por nodo, `changed=0`, `unreachable=0`, `failed=0` al repetir el playbook. |
| Contenido web | HTTP 200 y contenido esperado en ambos nodos. |
| Desviación controlada | El test alteró el HTML de web1; web2 permaneció sin cambios. |
| Modo de prueba | `--check --diff` detectó un cambio en web1 y cero en web2; la comprobación HTTP confirmó que no se escribió la corrección. |
| Recuperación | La aplicación del playbook corrigió web1; ambos sitios respondieron con HTTP 200 y contenido correcto. |
| Convergencia final | Ambos nodos terminaron con `ok=2 changed=0 unreachable=0 failed=0`. La prueba emitió `PASS: drift corrected; both nodes converge again`. |

### Incidencia de compatibilidad Windows/Linux

El primer arranque en Windows falló: el servicio inicializador terminó con código 2 e informó de una opción ilegal de shell. La inspección mediante `git ls-files --eol` confirmó archivos LF en el índice y CRLF en el árbol de trabajo. Se corrigió con reglas LF limitadas a este laboratorio (`.gitattributes`), normalización de los archivos de texto al construir las imágenes y una prueba de regresión en CI que reproduce CRLF deliberadamente antes de construir. Tras reconstruir, el inicializador terminó con código 0 y se validaron las conexiones y la prueba completa. No fue necesario borrar los volúmenes del laboratorio ni cambiar la configuración global de Git.

### Limitaciones

Se observó un aviso no bloqueante de deprecación de DSA emitido por la dependencia Cryptography; las identidades de este laboratorio usan Ed25519. No se ha eliminado el aviso ni se certifica producción, hardening integral, servidores físicos o VM completas. La deriva fue inducida por la prueba y su corrección se ejecutó bajo demanda, no mediante un agente residente.

Los resultados se han anonimizado: no se incluyen capturas originales, rutas personales, claves, inventarios reales, credenciales ni datos de empresas. La gestión de servidores reales exige controles adicionales y autorización independiente.

## Extensión opcional: hardening de VM con systemd

[Rol de hardening Ubuntu 22.04](hardening/README.md): SSH, UFW y fail2ban, independiente del entorno Compose. Con confirmaciones explícitas y validaciones de configuración. Implementación y controles de CI; pruebas funcionales e idempotencia en VM real pendientes. Los resultados históricos de los dos contenedores no validan este nuevo rol.
