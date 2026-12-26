# Hardening Linux con Ansible (Ubuntu 22.04 LTS)

[English](README.en.md) · [Laboratorio original](../README.md) · [Caso Azure](../../azure-sysadmin-lab/README.md)

## Objetivo y alcance

Convertir la configuración manual del laboratorio Azure en un rol reutilizable para **VM Ubuntu 22.04 de laboratorio con systemd**, acceso SSH por clave en TCP 22 y consola de recuperación. El playbook es independiente de los dos contenedores del laboratorio web. No se ejecuta por defecto, no modifica Azure y no está destinado a producción.

| Control | Implementación |
| --- | --- |
| SSH | Drop-in `00-portfolio-hardening.conf`: root y contraseña deshabilitados, teclado interactivo deshabilitado, 3 intentos y keepalive 300/2. Usa un nombre temprano para reducir conflictos con drop-ins de cloud-init; no elimina otros archivos. |
| Validación SSH | `sshd -t` y `sshd -T` global antes de recargar; si falla, restaura el archivo gestionado y detiene el play. |
| UFW | Permite OpenSSH antes de aplicar deny incoming / allow outgoing, activa UFW; no borra reglas preexistentes. |
| fail2ban | Jail `sshd`, backend systemd, 1 h / 10 min / 3 intentos; prueba configuración completa, activa servicio y comprueba jail. |
| Salvaguardas | Confirmaciones explícitas de acceso por clave y recuperación, usuario no root, VM con systemd, ejecución serial. |

El rol no prueba automáticamente el acceso desde una nueva sesión, no elimina reglas UFW existentes ni comprueba condiciones SSH `Match` particulares. El filtro sshd y su journalmatch efectivo dependen de la versión del paquete. La restauración del archivo no recupera cambios de firewall; conserva consola de recuperación y una sesión abierta.

## Uso en una VM desechable

Desde un controlador Linux/WSL con Python compatible con Ansible Core 2.20.10, ejecutar dentro de `projects/ansible-lab/hardening`. Instalar Ansible y ambas colecciones fijadas a commits oficiales de las versiones 14.1.0 y 1.1.5. La API de Galaxy devolvió HTTP 503 en CI; se especifica también la dependencia transitiva y se omite la resolución automática de dependencias.

```bash
python3 -m venv .venv-hardening
source .venv-hardening/bin/activate
pip install ansible-core==2.20.10
ansible-galaxy collection install --no-deps -r requirements.yml
cp inventory.example.ini inventory.local.ini
ansible-playbook -i inventory.local.ini site.yml --syntax-check
```

Antes de aplicar: editar el inventario local, confirmar identidad de host por canal independiente, probar conexión por clave **en una segunda sesión**, verificar sudo, asegurarse de que la consola de recuperación está disponible y que es una VM desechable. Revisar reglas UFW existentes (una denegación anterior puede bloquear SSH). No modificar servidores que ya prestan servicio.

```bash
ansible-playbook -i inventory.local.ini site.yml --limit ubuntu-lab \
  -e hardening_confirm=true \
  -e hardening_key_access_confirmed=true \
  -e hardening_recovery_confirmed=true
```

Los tres indicadores son confirmaciones del operador, no pruebas automáticas de acceso. El modo `--check` está deshabilitado deliberadamente: los paquetes y validaciones requieren un estado real. La CI comprueba sintaxis y rechazo sin confirmación; no ejecuta hardening en un host.

## Validación funcional pendiente

1. Repetir el playbook en la VM y exigir `changed=0` (sin contar cambios externos, caché de paquetes o drift); investigar si no converge.
2. Verificar `sudo sshd -T` y, si hay reglas Match, usar el contexto del usuario; abrir una segunda sesión mediante clave antes de cerrar la consola.
3. Verificar `sudo ufw status verbose` y `sudo fail2ban-client status sshd`; comprobar valores efectivos y el filtro del journal.
4. Probar bloqueo y recuperación desde una IP de ensayo distinta de la IP de administración en un entorno desechable, sin alterar la sesión de recuperación.
5. Conservar evidencia anonimizada, destruir la VM si es cloud y verificar limpieza.

**Estado:** implementación del rol y controles de CI; pruebas funcionales en una VM Ubuntu real pendientes. No se afirma idempotencia ni eficacia del bloqueo hasta realizar esas pruebas.
