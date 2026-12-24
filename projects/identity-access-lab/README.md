# Laboratorio de identidades: Active Directory y Azure RBAC

**Objetivo:** practicar organización de identidades, grupos de seguridad, mínimo privilegio y separación de ámbitos. Primera fase sin cuentas cloud ni cambios en el equipo anfitrión.

## Arquitectura

```mermaid
flowchart LR
  M[Fixture ficticio] --> P[Plan y pruebas Node.js]
  M -. referencia .-> D[AD DS: VM aislada jpm-lab.test]
  D --> O[OU JPM-Lab]
  O --> U[Usuarios deshabilitados]
  O --> G[Grupos globales de seguridad]
  O --> W[OU Workstations para GPO]
  M --> R[Modelo hipotético Azure RBAC]
  R --> B[Plantilla opcional Bicep: Reader]
```

**AD DS y Microsoft Entra ID son sistemas distintos.** El modelo no configura sincronización ni supone que grupos AD tengan identificadores Entra, y no reproduce la autorización real de Azure. No se conectan ambos entornos.

## Fase 1: comprobar el diseño sin servidor ni Azure

Requisitos: Node.js 22 o superior, sin dependencias externas. Desde la raíz:

```bash
node projects/identity-access-lab/model.cjs
node --test projects/identity-access-lab/model.test.cjs
```

El plan es determinista y no hace llamadas de red, escribe archivos, crea identidades ni consulta credenciales. Define una OU raíz, tres OUs hijas, dos grupos, tres usuarios ficticios deshabilitados y dos membresías directas. La simulación Azure limita la lectura de metadatos de control al grupo de recursos previsto.

| Identidad ficticia | Grupo | Ámbito hipotético |
| --- | --- | --- |
| lab-ana | LAB-Helpdesk | rg-lab-support: Reader |
| lab-luis | LAB-Observability | rg-lab-monitoring: Reader |
| lab-guest | Ninguno | Ningún acceso |

La prueba comprueba también denegación modelada de escritura, borrado, lectura de datos y modificación de roles, y rechaza ámbitos amplios, nombres peligrosos, duplicados y cuentas habilitadas. Es un modelo cerrado para enseñar principios, **no un motor de autorización**: no evalúa los permisos heredados, deny assignments, condiciones, grupos transitivos, identidades reales ni accesos efectivos. El estado deshabilitado es del fixture AD, no un estado de Entra.

## Fase 2: Active Directory real (validado en el laboratorio integrado)

La ejecución real del fixture, la GPO y las pruebas de acceso se documentan en [el laboratorio empresarial Windows](../windows-enterprise-lab/validation.md), 23/12/2026.

Utilizar una VM Windows Server con licencia/evaluación autorizada dentro de una red virtual aislada (no unida a redes profesionales). Crear snapshot antes de instalar el rol y antes de aplicar cambios. Nunca ejecutar en el host, en un dominio corporativo o en la red del trabajo.

1. En la VM, instalar AD DS y DNS desde Server Manager; promover la VM a controlador de un **bosque nuevo** llamado `jpm-lab.test`. Introducir de forma interactiva una contraseña DSRM única, no guardarla en archivos. El asistente puede reiniciar la VM. Configurar DNS interno, sin exposición a Internet.
2. En la consola PowerShell de la VM, con rol AD DS operativo y herramientas de administración, inspeccionar primero:

```powershell
Get-ADDomain -Identity 'jpm-lab.test'
.\Initialize-LabDirectory.ps1
.\Initialize-LabDirectory.ps1 -Apply -WhatIf
```

3. Solo si los destinos son los OUs y objetos ficticios esperados, aplicar y repetir la inspección:

```powershell
.\Initialize-LabDirectory.ps1 -Apply -Confirm
.\Initialize-LabDirectory.ps1
```

Sin `-Apply` el script es de solo lectura. Comprueba dominio, bosque y rol de controlador local, revisa colisiones y membresías de los objetos esperados, añade exclusivamente los recursos faltantes de la organización ficticia. No establece contraseñas ni habilita usuarios, no elimina objetos ni cambia privilegios de administración. Si encuentra grupos anidados, membresías inesperadas o usuarios habilitados, aborta; no realiza una limpieza automática. El fixture PowerShell es fijo, no acepta parámetros de destino arbitrarios. Si una ejecución parcial falla, revisar el estado antes de reintentar.

4. Verificar de forma independiente mediante AD Users and Computers: OUs correctas, tres cuentas deshabilitadas, dos grupos globales de seguridad no privilegiados, pertenencias exactas y cero elementos faltantes en la nueva inspección. No publicar SID, DN de usuarios reales, credenciales ni datos de red.

### Ejercicio de GPO (validado en JPM-CL1)

En Group Policy Management crear una GPO sin enlazar y revisar su configuración. En una segunda VM cliente aislada, unir un equipo de prueba al dominio usando cuenta ficticia autorizada creada específicamente para la prueba; mover **solo ese objeto de equipo** a la OU Workstations. Enlazar la GPO únicamente a Workstations, configurar una política de equipo de bloqueo de sesión por inactividad, y verificar con `gpresult /r` y la política efectiva de la VM. No enlazar en la raíz del dominio ni a Domain Controllers; no editar Default Domain Policy. Conservar el enlace únicamente para la demostración en la OU de prueba; retirar al desmantelar el laboratorio. El ejercicio de cinco minutos fue aplicado y observado en JPM-CL1 según el operador.

## Fase 3: Azure RBAC (asignaciones reales verificadas en portal)

El archivo [azure-reader.bicep](azure-reader.bicep) define una asignación **Reader** a un grupo Entra existente en un grupo de recursos existente. No solicita información de cuenta ni crea máquinas, redes, grupos de recursos o suscripciones. CI compila Bicep sin autenticación y comprueba el contrato de la plantilla; nunca la despliega. [Guía Azure y Entra](azure-runbook.md): pruebas offline y procedimiento opcional de inspección de solo lectura. Nunca desplegar sobre un tenant de empresa. Un despliegue real cambiaría permisos y requiere aprobación separada, verificación del tenant/ámbito y del grupo de destino. No prometer coste cero si posteriormente se crean recursos de Azure.

El 23/12/2026 se verificaron en los portales personales dos grupos de recursos vacíos en Spain Central y los grupos Entra LAB-Helpdesk y LAB-Observability, de seguridad y membresía asignada, creados sin miembros. El 24/12/2026 se asignó Reader a cada grupo en su respectivo ámbito y se verificó en IAM la asignación directa y la ausencia de asignaciones cruzadas. No se ha probado autorización efectiva de un usuario. Consultar [evidencias](validation.md).

Lectura de control no implica lectura de datos de una cuenta de almacenamiento; la evaluación efectiva depende de todas las asignaciones del usuario, herencias y políticas. Consultar [asignaciones Azure RBAC](https://learn.microsoft.com/en-us/azure/role-based-access-control/role-assignments), [plantillas de roles](https://learn.microsoft.com/azure/role-based-access-control/role-assignments-template), [AD DS](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/) y [cmdlets AD](https://learn.microsoft.com/en-us/powershell/module/activedirectory/).

## Fase 4: piloto Microsoft Intune (cloud configurado, dispositivo pendiente)

[Guía de Intune e híbrido](intune-hybrid-runbook.md): plan de un cliente cloud-only desechable, diagnóstico de unión a Entra sin escribir datos, alcance mínimo de políticas, bloqueo por inactividad de 300 segundos, cumplimiento y reversión. El diagnóstico no certifica inscripción MDM. Se propone un segundo bosque aislado para explorar Entra Connect en staging; no se ha conectado, inscrito ni sincronizado ningún equipo. El 24/12/2026 el tenant Azure anterior no tenía licencias Intune y devolvió 401. Posteriormente, en un segundo tenant dedicado e independiente, se verificó Intune activo, se creó un usuario piloto licenciado y dos grupos de alcance, se publicó un perfil de cumplimiento (firewall y arranque seguro) asignado solo al grupo de usuario piloto y se creó el perfil de bloqueo de 300 segundos sin asignarlo. La inscripción, aplicación efectiva, despliegue de aplicaciones y sincronización híbrida siguen pendientes.

## Estado de validación

- Modelo local: pruebas Node.js, sin red ni credenciales.
- Script PowerShell: sintaxis/análisis estático mediante CI general del repositorio; fixture ejecutado en AD DS aislado, con adaptación para la localización del grupo predeterminado.
- GPO, unión al dominio e identidades: validadas en el laboratorio Windows integrado. Azure: validación offline de la plantilla y de capturas sintéticas; base cloud y asignaciones Reader verificadas en portal; sin despliegue de Bicep ni prueba de autorización efectiva con usuarios.
- [Evidencias de pruebas locales](validation.md).
