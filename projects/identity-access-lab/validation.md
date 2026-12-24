# Validación — primera fase (22/12/2026)

Resultado observado en Node.js 24: **6 pruebas correctas, 0 fallos**. La comprobación offline se realiza con `node --test projects/identity-access-lab/model.test.cjs`. Esta prueba no instala servicios ni inicia sesión en ninguna cuenta. Verifica una fixture ficticia y un modelo limitado de acceso.

| Comprobación | Alcance |
| --- | --- |
| Estructura | 3 OUs hijas, 2 grupos, 3 cuentas ficticias deshabilitadas, 2 membresías |
| Repetibilidad | Plan determinista sin mutación del fixture |
| Separación | Lectura hipotética limitada al ámbito asignado |
| Operaciones rechazadas | Escritura, borrado, lectura de datos, asignación de roles |
| Rechazo de entradas | Ámbitos amplios y roles privilegiados |
| Invariantes | Dominio de prueba fijo, usuarios deshabilitados, nombres y grupos válidos |

## Validación integrada — 23/12/2026

El [laboratorio empresarial Windows](../windows-enterprise-lab/validation.md) documenta la promoción AD DS, DNS A/SRV, creación del fixture, GPO efectiva, acceso SMB de las tres identidades y deshabilitación final. Se resolvió la localización del grupo predeterminado mediante su RID 513. El resultado comunicado de la última inspección fue correcto; no se conserva un informe completo de dcdiag ni una prueba real de colisiones. Las seis pruebas de la primera fase siguen siendo offline. En esta fase integrada no se desplegó infraestructura cloud.

## Preparación Azure — 23/12/2026

22 pruebas nuevas de Node.js 24 ejecutadas localmente: 22 correctas, 0 fallos. Cubren discrepancias de tenant/suscripción/grupo, ausencia de Reader, herencias, permisos inesperados, entradas incompletas y contrato ARM sintético. Se incorpora compilación Bicep y validación del ARM emitido a CI; consultar el resultado de GitHub Actions. Estas pruebas fueron offline y no ejecutaron el procedimiento de Azure CLI ni concedieron permisos. Ver [guía](azure-runbook.md).

## Preparación Intune e híbrido — 23/12/2026

16 pruebas nuevas en Node.js 24: 16 correctas, 0 fallos. Capturas sintéticas de dsregcmd: contexto del tenant y dispositivo, flags de unión, autenticación, MDM URL, entradas incompletas/duplicadas y salida sin identificadores. La presencia de MDM URL nunca certifica inscripción ni cumplimiento. CI ejecuta las mismas pruebas. No se ha inscrito ningún dispositivo, aplicado perfiles, contratado licencias ni conectado Entra Connect. El procedimiento real y los criterios pendientes se describen en [Intune e híbrido](intune-hybrid-runbook.md).

## Preparación cloud real — 23/12/2026

Observación directa en los portales Azure y Entra sobre una suscripción personal de laboratorio activa y Entra Free. Se crearon y verificaron en las listas los siguientes objetos ficticios:

| Objeto | Resultado observado |
| --- | --- |
| rg-lab-support | Grupo de recursos en Spain Central |
| rg-lab-monitoring | Grupo de recursos en Spain Central |
| LAB-Helpdesk | Grupo de seguridad cloud, membresía Assigned |
| LAB-Observability | Grupo de seguridad cloud, membresía Assigned |

Ambos grupos Entra se crearon sin miembros ni propietarios seleccionados. No se desplegaron VMs, almacenamiento ni otros recursos facturables; no se modificó la modalidad de facturación. En esta fase inicial no se aplicaron roles RBAC, ni se crearon usuarios de prueba, ni se ejecutó el evaluador contra la API real. La verificación de autorización efectiva, Intune e identidad híbrida permanece pendiente. Se omiten identificadores, cuenta, credenciales y capturas sin anonimizar.


## Azure RBAC real — 24/12/2026

Se verificaron los dos ámbitos vacíos (0 recursos listados) y se aplicaron dos asignaciones de rol integrado Reader por el portal Azure IAM, sin ámbitos de suscripción ni roles privilegiados nuevos.

| Grupo | Ámbito directo | Papel observado | Comprobación en el ámbito contrario |
| --- | --- | --- | --- |
| LAB-Helpdesk | rg-lab-support | Reader, This resource, condición None | rg-lab-monitoring: Role assignments (0), Deny assignments (0) |
| LAB-Observability | rg-lab-monitoring | Reader, This resource, condición None | rg-lab-support: Role assignments (0), Deny assignments (0) |

Listas IAM de cada grupo de recursos: una asignación directa Reader al grupo dedicado y el Owner preexistente heredado de la suscripción. Las comprobaciones cruzadas se realizaron con Check access, Current role assignments. No se crearon usuarios ni se probaron peticiones autenticadas como ellos. No se ejecutó Bicep ni el evaluador de CLI sobre datos reales. El acceso efectivo de usuario sigue pendiente.

## Comprobación previa Intune — 24/12/2026

El portal de Entra mostró plan Free, 1 usuario y 2 grupos; Licenses > All products indicó `No account skus found`. El centro de administración Intune permitió abrir el inicio, pero Tenant admin > Tenant status devolvió `401 No Permission`. No se puede verificar el servicio MDM operativo; no se activó ninguna prueba, licencia, política ni inscripción. No se modificó AD DS ni la facturación. La cuenta Azure mostraba 200 USD de crédito disponible al abrir el portal.


## Intune: piloto cloud independiente — 24/12/2026

El intento anterior corresponde al tenant Azure sin licencias. Se habilitó un **segundo tenant de laboratorio** independiente, sin conectarlo al AD DS ni al tenant Azure anterior. En el portal Intune se verificaron autoridad MDM Microsoft Intune, estado activo, región Europa y 25 licencias de evaluación. En Microsoft 365 se verificó la evaluación activa, facturación periódica desactivada, fecha de expiración visible y 2 de 25 licencias asignadas. No se contrató otro producto.

| Objeto / configuración | Evidencia observada |
| --- | --- |
| Usuario de prueba cloud-only | Creación correcta, tipo Miembro, sin roles asignados, licencia Intune guardada |
| JPM-MDM-Pilot | Grupo de seguridad cloud Assigned, un usuario piloto y cero dispositivos en el resumen de asignación |
| JPM-MDM-Pilot-Devices | Grupo de seguridad cloud Assigned creado sin miembros |
| JPM-Windows-Compliance-Pilot | Perfil de cumplimiento Windows creado correctamente, Secure Boot y firewall requeridos, marca no conforme inmediata, asignado solo a JPM-MDM-Pilot |
| JPM-MDM-Lock | Perfil del catálogo Windows creado correctamente, límite de inactividad 300 segundos, sin asignaciones |

No se ha inscrito ningún dispositivo ni se ha probado la aplicación de ninguna directiva. No se ha asignado el perfil de bloqueo, desplegado aplicaciones, probado autorización efectiva de usuario, activado Conditional Access, conectado Entra Connect ni modificado el laboratorio Windows previo. La evaluación de cumplimiento no configura por sí misma el firewall ni Secure Boot. Se omiten identificadores, credenciales, cuenta de facturación y datos personales. La siguiente prueba requiere una VM desechable y autenticación interactiva del usuario piloto.
