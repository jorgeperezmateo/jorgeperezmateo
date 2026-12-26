# Laboratorio SysAdmin en Azure con Terraform

![Azure](https://img.shields.io/badge/Azure-cloud-0078D4) ![Terraform](https://img.shields.io/badge/Terraform-IaC-844FBA) ![Linux](https://img.shields.io/badge/Linux-Ubuntu-E95420) ![UFW](https://img.shields.io/badge/UFW-firewall-555555)

[English](README.en.md) · [Portfolio técnico](../../README.md)

## Resumen ejecutivo

Laboratorio personal desplegado en Microsoft Azure (`belgiumcentral`) para practicar administración Linux, segmentación de red, control de acceso SSH, resolución de incidencias de Terraform y Azure CLI, y endurecimiento inicial del sistema operativo.

**Estado documentado:** red y VM Ubuntu aprovisionadas; acceso SSH habilitado mediante IP pública estándar y restricción de origen; firewall local configurado. El almacenamiento existe en Azure pero está temporalmente desacoplado del estado de Terraform. El despliegue no se presenta como completamente reproducible ni como una infraestructura de producción.

## Arquitectura desplegada

| Capa | Recurso | Configuración observada o comunicada |
| --- | --- | --- |
| Organización | Grupo de recursos `<RESOURCE_GROUP>` | Región `belgiumcentral` |
| Red virtual | `vnet-sysadmin-lab` | Subredes `snet-mgmt` y `snet-app` |
| Perímetro | NSG | Regla SSH 22/tcp restringida a la IP de origen autorizada `<TU_IP_PUBLICA>` |
| Interfaz | `nic-vm-linux-01` | IP privada `<IP_PRIVADA_VM>`; configuración IP `internal` |
| Acceso externo | `pip-vm-linux-lab-01` | IP pública estándar asociada posteriormente a la NIC; valor omitido |
| Cómputo | `vm-linux-lab-01` | Ubuntu, usuario `sysadmin` con pertenencia a `sudo` |
| Almacenamiento | `<STORAGE_ACCOUNT>` | Cuenta aprovisionada en Azure; temporalmente fuera del estado Terraform |

Los identificadores específicos del grupo y de la cuenta de almacenamiento, así como las direcciones IP, se han sustituido por placeholders. Se conservan los nombres lógicos necesarios para explicar el flujo. No se incluyen IDs de suscripción, credenciales ni estado de Terraform.

## Incidencias reales (post-mortem)

| Incidencia | Síntoma | Causa o condición observada | Resolución / alcance |
| --- | --- | --- | --- |
| Storage: timeout y 404 | `terraform plan` / `import` fallaban con `404 ResourceNotFound` al consultar propiedades de sitio web estático, aunque la cuenta figuraba en `Succeeded`. | Bloqueo durante la lectura de propiedades por el proveedor; causa raíz del 404 no confirmada. | Uso puntual de `-target` para aislar recursos de cómputo y red. Storage desacoplado del flujo crítico; reconciliación pendiente. |
| NIC sin IP pública | La VM solo tenía IP privada; SSH directo desde el puesto de trabajo no era posible. | Ausencia de IP pública asociada a la configuración IP de la NIC. | Aprovisionamiento de IP pública estándar y asociación a `internal` de `nic-vm-linux-01`. |
| Azure CLI: ResourceNotFound y parseo | Fallos en subcomandos de asociación y al pasar referencias JSON desde PowerShell. | Discrepancias de nombres/rutas y problemas de parseo de las referencias. | Inventario contrastado mediante `az network nic list` y actualización directa de la configuración IP. |
| Entornos residuales | Necesidad de confirmar el inventario de grupos activos tras las pruebas. | Existían entornos previos que podían dejar recursos residuales. | Verificación de grupos activos: solo constaban el laboratorio vigente y `NetworkWatcherRG`. No se documenta una nueva eliminación. |

### Lección operativa

El uso de `-target` fue una medida diagnóstica puntual, no el flujo normal de despliegue. Los cambios manuales de emergencia deben reconciliarse con la configuración `.tf` y el `tfstate` antes de considerar estable el ciclo de IaC. La resolución del bloqueo de Storage y la convergencia completa siguen pendientes.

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

## Cómo reproducir / Próximos pasos

### Reproducción del escenario

1. Preparar un entorno propio autorizado en Azure for Students en `belgiumcentral`, con Terraform y Azure CLI.
2. Recuperar la configuración Terraform original, revisar el grupo de recursos y las subredes de gestión y aplicación, y definir la IP de origen autorizada.
3. Revisar `terraform plan` antes de operar. Si reaparece el fallo de Storage, aislar y documentar el diagnóstico; no asumir que `-target` resuelve la causa.
4. Confirmar inventario de la NIC con `az network nic list`, asociación de la IP pública y configuración de la regla SSH.
5. En la VM, repetir las comprobaciones de actualización, puertos, recursos y UFW de la sección anterior.
6. Reconciliar los cambios manuales de Azure con la configuración y el estado de Terraform.

El código `.tf`, los parámetros y el estado del despliegue original no se han proporcionado para publicación; este README es un informe técnico del caso, no un runbook ejecutable completo.

### Siguiente iteración

- Investigar el fallo de lectura de Storage y reincorporar de forma controlada los recursos al estado de Terraform.
- Automatizar endurecimiento SSH: `PermitRootLogin no`, `PasswordAuthentication no` y `fail2ban`; cambios todavía pendientes.
- Automatizar el despliegue de monitorización con Ansible.
- Documentar evidencias de las pruebas, sin incluir identificadores o secretos.

> **Costes y limpieza (Azure for Students):** supervisar el consumo y revisar los recursos al terminar. `terraform destroy` elimina los recursos gestionados por ese estado, pero puede dejar recursos desacoplados o creados manualmente. Como alternativa, `az group delete` elimina todo el grupo indicado y sus recursos; verificar que se trata exclusivamente del laboratorio y que no contiene recursos que deban conservarse antes de ejecutarlo. Comprobar el inventario final y los posibles costes residuales. No se afirma que la limpieza final se haya ejecutado.
