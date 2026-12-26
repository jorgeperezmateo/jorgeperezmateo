# Laboratorio SysAdmin en Azure con Terraform

![Azure](https://img.shields.io/badge/Azure-cloud-0078D4) ![Terraform](https://img.shields.io/badge/Terraform-IaC-844FBA) ![Linux](https://img.shields.io/badge/Linux-Ubuntu-E95420) ![UFW](https://img.shields.io/badge/UFW-firewall-555555)

[English](README.en.md) · [Portfolio técnico](../../README.md)

## Resumen ejecutivo

Laboratorio personal desplegado en Microsoft Azure (`belgiumcentral`) para practicar administración Linux, segmentación de red, control de acceso SSH, resolución de incidencias de Terraform y Azure CLI, y endurecimiento inicial del sistema operativo.

**Estado final comunicado:** laboratorio desplegado, reconciliado sin drift, endurecido manualmente y eliminado. Se documentan 11 recursos del estado destruidos (10 recursos Azure y un `random_string` auxiliar). Se publica el código Terraform reconciliado, no el estado ni los secretos. No es un entorno de producción.

## Arquitectura desplegada

| Capa | Recurso | Configuración observada o comunicada |
| --- | --- | --- |
| Organización | Grupo de recursos `<RESOURCE_GROUP>` | Región `belgiumcentral` |
| Red virtual | `vnet-sysadmin-lab` | VNet `10.10.0.0/16`; `snet-app` (`10.10.1.0/24`) y `snet-mgmt` (`10.10.2.0/24`) |
| Perímetro | NSG | Asociado a `snet-app`: SSH 22/tcp solo desde `<TU_IP_PUBLICA>/32`, seguido de `Deny-All-Inbound` |
| Interfaz | `nic-vm-linux-01` | IP privada `<IP_PRIVADA_VM>`; configuración IP `internal` |
| Acceso externo | `pip-vm-linux-lab-01` | IP pública estándar asociada posteriormente a la NIC; valor omitido |
| Cómputo | `vm-linux-lab-01` | Ubuntu 22.04 LTS Gen2, `Standard_B2als_v2`, usuario `sysadmin` con pertenencia a `sudo` |
| Almacenamiento | `<STORAGE_ACCOUNT>` | Standard LRS, TLS 1.2; incluida en el estado final |

Los identificadores específicos del grupo y de la cuenta de almacenamiento, así como las direcciones IP individuales, se han sustituido por placeholders. Se conservan los nombres lógicos necesarios para explicar el flujo. No se incluyen IDs de suscripción, credenciales ni estado de Terraform.

## Incidencias reales (post-mortem)

| Incidencia | Síntoma | Causa o condición observada | Resolución / alcance |
| --- | --- | --- | --- |
| Storage: timeout y 404 | `terraform plan` / `import` fallaban con `404 ResourceNotFound` al consultar propiedades de sitio web estático, aunque la cuenta figuraba en `Succeeded`. | Bloqueo durante la lectura de propiedades por el proveedor; causa raíz del 404 no confirmada. | Uso puntual de `-target` para aislar recursos de cómputo y red. Storage desacoplado temporalmente del flujo crítico; incluido en el estado final comunicado. |
| NIC sin IP pública | La VM solo tenía IP privada; SSH directo desde el puesto de trabajo no era posible. | Ausencia de IP pública asociada a la configuración IP de la NIC. | Aprovisionamiento de IP pública estándar y asociación a `internal` de `nic-vm-linux-01`. |
| Azure CLI: ResourceNotFound y parseo | Fallos en subcomandos de asociación y al pasar referencias JSON desde PowerShell. | Discrepancias de nombres/rutas y problemas de parseo de las referencias. | Inventario contrastado mediante `az network nic list` y actualización directa de la configuración IP. |
| Entornos residuales | Necesidad de confirmar el inventario de grupos activos tras las pruebas. | Existían entornos previos que podían dejar recursos residuales. | Verificación de grupos activos: solo constaban el laboratorio vigente y `NetworkWatcherRG`. El cierre posterior está documentado más abajo. |

### Lección operativa

El uso de `-target` fue una medida diagnóstica puntual, no el flujo normal de despliegue. Los cambios manuales de emergencia deben reconciliarse con la configuración `.tf` y el `tfstate` antes de considerar estable el ciclo de IaC. La convergencia final se comunicó como correcta; no se ha atribuido una causa raíz definitiva al error 404.

## Validación y hardening inicial

Las siguientes comprobaciones proceden del registro de ejecución facilitado por el operador. No se aportan capturas, salidas completas ni una comprobación independiente desde este repositorio.

| Control | Resultado comunicado |
| --- | --- |
| Actualización del sistema | `apt update && apt upgrade` ejecutado |
| Puertos en escucha | `ss -tulpn`: `sshd` en 22/tcp y servicios locales/red esperados |
| Almacenamiento | Aproximadamente 27 GB libres en `/`; 8 % de uso |
| Memoria | 3,8 GiB totales; 3,3 GiB disponibles |
| Privilegios | Usuario `sysadmin` pertenece a `sudo` |
| UFW | Activo; política por defecto `deny (incoming)` / `allow (outgoing)`; perfil `OpenSSH` permitido en 22/tcp |
| NSG | SSH restringido a la IP de origen autorizada según el registro |

El NSG limita el origen del tráfico SSH en Azure. UFW aporta una segunda capa local con el perfil OpenSSH; no se ha documentado una restricción local adicional por IP. No se afirma que se haya verificado conectividad desde un origen no autorizado ni que se haya completado una auditoría de seguridad.

## Reconciliación Terraform y cierre

- Proveedores: `azurerm ~> 3.100` y `random ~> 3.6`; versiones bloqueadas en `.terraform.lock.hcl`.
- Incorporación de `azurerm_public_ip.vm_pip` a `main.tf`, asociación a la NIC e importación al estado.
- Ajuste de `vm_agent_platform_updates_enabled = true` en la VM.
- Resultado de `terraform plan` antes de destruir:

```text
No changes. Your infrastructure matches the configuration.
```

| Comprobación de cierre | Resultado comunicado |
| --- | --- |
| `terraform destroy` | 11 recursos destruidos |
| `az group exists --name <resource-group>` | `false` |
| `terraform state list` | Vacío |

La revisión del código confirma los 11 bloques de recursos, incluyendo el generador de sufijo; las salidas de ejecución han sido comunicadas y no se han vuelto a ejecutar desde el repositorio.

## Hardening SSH y fail2ban

Configuración manual aplicada en el host, según el registro:

```text
# /etc/ssh/sshd_config.d/99-hardening.conf
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
MaxAuthTries 3
ClientAliveInterval 300
ClientAliveCountMax 2
```

- `sudo sshd -t`: sin errores; servicio `ssh` activo.
- UFW activo: entrada denegada por defecto, salida permitida, perfil OpenSSH habilitado.
- fail2ban activo (`active (running)`); `/etc/fail2ban/jail.local` con `backend = systemd`, `bantime = 1h`, `findtime = 10m`, `maxretry = 3`; jail `sshd` leyendo `_SYSTEMD_UNIT=sshd.service + _COMM=sshd`.

La validación de sintaxis no demuestra por sí sola el valor efectivo de cada directiva (orden de inclusión de drop-ins) ni el bloqueo real de intentos fallidos. Quedan pendientes comprobar `sshd -T`, acceso con clave desde una segunda sesión y un ensayo controlado de fail2ban en un entorno desechable.

## Cómo reproducir / Próximos pasos

Los archivos [main.tf](main.tf), [variables.tf](variables.tf), [outputs.tf](outputs.tf) y el lock de proveedores proceden de la configuración local reconciliada. Las descripciones de variables se han normalizado a UTF-8. No se publica el estado, el plan guardado, las variables reales ni las claves.

1. Preparar Terraform >= 1.5, Azure CLI, una suscripción autorizada y una clave SSH propia.
2. Copiar `terraform.tfvars.example` a `terraform.tfvars` localmente y sustituir todos los valores de ejemplo; confirmar región y disponibilidad de tamaño de VM. No permitir SSH desde cualquier origen.
3. Ejecutar `terraform init`, `terraform validate` y `terraform plan`. Revisar el plan y los costes; solo entonces `terraform apply` si se desea crear el laboratorio.
4. Validar conectividad y aplicar hardening de manera controlada, conservando una sesión SSH con clave y acceso de recuperación. No automatizar el cierre de SSH sin validar la configuración efectiva.
5. Al terminar, revisar el alcance de `terraform destroy` y eliminar únicamente el laboratorio; verificar grupo y estado.

Siguiente iteración: validar el [rol Ansible de SSH, UFW y fail2ban](../ansible-lab/hardening/README.md) en una VM Ubuntu 22.04, incluida idempotencia y acceso efectivo; preparar monitorización. El rol está implementado de manera separada, pendiente de pruebas funcionales en VM.

> **Costes (Azure for Students):** cada nuevo despliegue puede consumir crédito. Revisar el inventario tras `terraform destroy`; recursos creados manualmente o fuera del estado podrían persistir. `az group delete` elimina todos los recursos del grupo indicado: comprobar su alcance y dependencias antes de utilizarlo. El cierre anterior fue verificado por el operador; no se ha recreado la infraestructura para esta actualización.
