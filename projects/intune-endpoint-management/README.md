# JPM IT Lab — Administración de dispositivos en la nube con Microsoft Intune y Entra ID (Hyper-V)

## Ficha técnica para administración de sistemas

**Objetivo.** Validar gestión centralizada de dispositivos en un piloto personal de Microsoft Intune y Entra ID.

**Arquitectura e implementación.** Una VM Windows 11 en Hyper-V, unión cloud-only, inscripción manual MDM, cumplimiento, perfiles de configuración y distribución de aplicaciones a grupos piloto.

**Diagnóstico.** Error `0x80072ee7`: diagnóstico DHCP/DNS comunicado por el operador y comunicación posterior observada en Intune. La causa no se verificó de forma independiente.

**Validación.** Bloqueo configurado a 300 s, PowerToys instalado y sincronización posterior al error; [caso técnico y evidencias](#caso-práctico-error-de-sincronización-0x80072ee7).

**Seguridad, reproducción y límites.** Usar únicamente tenant y dispositivo piloto autorizados, sin asignaciones globales ni publicar identificadores. Inscripción automática, acceso condicional e identidad híbrida pendientes.


[English version](README.en.md) · [Laboratorio de identidades relacionado](../identity-access-lab/)

**Fecha de documentación y verificación:** 25/12/2026. **Entorno:** laboratorio personal aislado de producción. **Estado:** piloto funcional, con recuperación de comunicación observada en el portal.

## Resumen ejecutivo

Diseño y administración de un endpoint Windows 11 virtualizado en Hyper-V, unido a Microsoft Entra ID e inscrito manualmente en Microsoft Intune. El objetivo es practicar Modern Workplace: gestión centralizada, cumplimiento, alcance de directivas, despliegue de aplicaciones y diagnóstico estructurado de incidencias MDM. Se documenta una incidencia real del laboratorio, no de un cliente o empresa.

## Arquitectura

```mermaid
flowchart TB
  E[Microsoft Entra ID] --- I[Microsoft Intune]
  subgraph H[Host Hyper-V]
    V[VM Windows 11]
    N[Conmutador virtual: DHCP y DNS]
    V --- N
  end
  V -->|Identidad cloud| E
  N -->|HTTPS hacia servicios de Microsoft| I
  I -.->|MDM y distribución de aplicaciones| V
```

| Componente | Diseño |
| --- | --- |
| Hipervisor | Hyper-V, host Windows local |
| Endpoint | Una VM Windows 11; unión Entra cloud-only, sin AD DS |
| Identidad | Usuario ficticio sin rol administrativo y entorno de laboratorio dedicado |
| Gestión | Microsoft Intune MDM; extensión IME para cargas compatibles |
| Red | Conmutador virtual con DHCP y DNS, salida a Internet; sin unir la VM al dominio AD DS del laboratorio anterior |
| Alcance | Grupos de usuario y dispositivo piloto, sin asignaciones globales |

## Implementación y pruebas

1. Preparar e instalar Windows 11 en la VM independiente; reservar la red privada del laboratorio AD DS para ese entorno.
2. Unir la VM a Entra ID durante la configuración inicial y confirmar identidad cloud-only. Ante el fallo del descubrimiento automático de MDM, completar la inscripción manual mediante el endpoint público de Microsoft. No se demostró inscripción automática.
3. En Intune, comprobar inventario, comunicación y pertenencia al grupo piloto antes de dirigir perfiles o aplicaciones al dispositivo.
4. Crear un perfil de cumplimiento que requiera firewall y arranque seguro. La evaluación de cumplimiento no activa estos controles por sí sola.
5. Aplicar desde Settings Catalog el límite de inactividad de inicio de sesión interactivo de 300 segundos solo al grupo piloto. Observar el bloqueo tras cinco minutos.
6. Distribuir Microsoft PowerToys mediante Microsoft Store (new) con intención Required para el grupo de dispositivos; verificar instalación en el portal y lanzamiento en la VM.

### Herramientas de diagnóstico

- Configuración → Cuentas → Acceso al trabajo o escuela → Información → Sincronizar / Crear informe.
- Informe avanzado MDM: `C:\Users\Public\Documents\MDMDiagnostics\MDMDiagReport.html`.
- `dsregcmd /status`: estados de unión y autenticación, URLs de MDM. La presencia de URLs no demuestra inscripción.
- IME: el operador informó de `EnforcementCompleted`; no se conserva una extracción independiente de los logs que permita atribuir ese estado a una carga concreta. El éxito de las directivas MDM nativas se verifica por su informe específico y el efecto observado, no por IME en general.

## Caso práctico: error de sincronización 0x80072ee7

**Síntoma (25/12/2026, 20:39):** al solicitar la sincronización en Configuración de Windows apareció el error `0x80072ee7`, comunicado por el operador. Microsoft lo identifica como `ERROR_INTERNET_NAME_NOT_RESOLVED` (12007): fallo de resolución de un nombre o dirección. El código por sí solo no demuestra un fallo de DHCP.

**Diagnóstico:** según la investigación local comunicada, el adaptador de la VM había perdido la concesión DHCP y no alcanzaba el servicio DNS. Se priorizó la conectividad local y la resolución del nombre público `r.manage.microsoft.com`, antes de investigar proxy, firewall, TLS o certificados.

**Procedimiento comunicado:** renovación DHCP, limpieza de caché DNS y comprobación de resolución. Los siguientes comandos reproducen el procedimiento; no publicar sus salidas sin anonimizar.

```powershell
# Solo en la VM piloto, desde consola local, con permisos adecuados.
# Inspección inicial:
ipconfig /all
nslookup r.manage.microsoft.com
# Si se confirma el fallo DHCP: puede interrumpir temporalmente la red.
ipconfig /release
ipconfig /renew
ipconfig /flushdns
nslookup r.manage.microsoft.com
# Comprobación adicional recomendada (no registrada en el caso):
Test-NetConnection r.manage.microsoft.com -Port 443
```

Si DNS resuelve pero HTTPS no funciona, revisar proxy, rutas, filtrado y requisitos oficiales de red sin desactivar las protecciones. Si la conectividad es correcta pero el fallo MDM persiste, revisar los eventos de DeviceManagement-Enterprise-Diagnostics-Provider y los registros correspondientes de IME. No desinscribir ni borrar el dispositivo como primer paso.

**Resultado:** el portal mostraba última sincronización a las 20:40 del 25/12/2026, posterior al error comunicado de las 20:39; inventario administrado, propiedad corporativa y cumplimiento correcto. Esto respalda la recuperación de comunicación, pero no mide duración exacta ni demuestra por sí solo la causa raíz o qué comando produjo la recuperación. No se ha reproducido la incidencia deliberadamente.

## Evidencias y límites

| Prueba | Resultado | Fuente |
| --- | --- | --- |
| Entra cloud-only | AzureAdJoined YES, DomainJoined NO, AzureAdPrt YES | Verificación local comunicada, 24/12 |
| Inscripción manual MDM | VM administrada por Intune | Portal y Configuración, 24/12 |
| Cumplimiento | Dos perfiles conformes, incluido el piloto | Portal revisado el 25/12; contactos de perfil del 24/12 |
| Bloqueo | Perfil de configuración Correcto; bloqueo observado a cinco minutos | Portal y prueba local del 24/12 |
| PowerToys | Required, Instalado; apertura automática observada | Portal y prueba local |
| Recuperación | Última sincronización 25/12/2026, 20:40 | Portal, posterior al error comunicado |
| DHCP/DNS e IME | Diagnóstico y estado comunicados por el operador | Sin logs originales ni prueba independiente de la causa |

No se publican correos, nombres internos de equipos/grupos, identificadores, direcciones IP privadas, MAC, información de facturación, informes completos ni capturas originales. Las evidencias son resúmenes normalizados; las comprobaciones del repositorio no sustituyen validaciones funcionales de Intune. Pendientes: auditoría local por ajuste, prueba controlada de retirada, anillo de actualización, inscripción automática, acceso condicional e identidad híbrida.

## Competencias

Windows 11 y Hyper-V; Entra ID; Intune MDM; despliegue de aplicaciones; seguridad y cumplimiento; DHCP/DNS; troubleshooting L2; documentación y verificación de resultados.

## Referencias

- [Microsoft Learn: interpretación del error 0x80072ee7](https://learn.microsoft.com/es-es/defender-endpoint/security-intelligence-update-tshoot)
- [Microsoft Learn: extensión de administración de Intune](https://learn.microsoft.com/en-us/intune/device-management/tools/management-extension-windows)
- [Microsoft Learn: diagnóstico dsregcmd](https://learn.microsoft.com/en-us/entra/identity/devices/troubleshoot-device-dsregcmd)
- [Guía del piloto y límites de identidad híbrida](../identity-access-lab/intune-hybrid-runbook.md)
