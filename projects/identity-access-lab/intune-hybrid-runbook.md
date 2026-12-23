# Piloto de Microsoft Intune y diseño híbrido

Estado: diagnóstico offline validado con capturas sintéticas. El 24/12/2026 Entra mostró `No account skus found` y el estado del tenant Intune devolvió `401 No Permission`. No hay inscripción, licencia activada, política publicada ni sincronización efectiva. No iniciar el piloto hasta disponer de licencia válida y permisos comprobados. No se toca el laboratorio Windows ya validado.

## 1. Arquitectura del piloto

| Componente | Diseño |
| --- | --- |
| Tenant | Personal dedicado, nunca el del trabajo |
| Cliente | JPM-MDM1, VM desechable Windows 11 Pro/Enterprise con licencia autorizada, generación 2, Secure Boot y vTPM |
| Red | Salida a Internet mediante red virtual separada; sin conexión al switch privado JPM-LAB ni exposición entrante |
| Identidad | Usuario ficticio sin rol administrativo, con licencias adecuadas |
| Grupos | JPM-MDM-Pilot-Users (solo usuario de prueba) y JPM-MDM-Pilot-Devices (solo VM nueva) |
| Exclusiones | Host JORGE, JPM-DC1, JPM-FS1, JPM-CL1, usuarios reales y grupos globales |

Antes de comenzar: verificar espacio libre, copia de configuración del laboratorio, soporte de versión Windows, licencia y coste/renovación. No activar automáticamente una prueba comercial. Mantener acceso de recuperación local de la nueva VM, no reutilizar contraseñas ni publicar claves BitLocker. No usar checkpoints como sustituto de backups ni revertir una VM inscrita sin revisar su identidad cloud.

## 2. Entra ID e inscripción MDM

Solo cuando exista un tenant personal autorizado con licencias vigentes:

1. Abrir [Microsoft Entra](https://entra.microsoft.com/) e [Intune](https://intune.microsoft.com/), verificar tenant y cuenta.
2. Crear el usuario ficticio y el grupo piloto de usuarios; comprobar que no tienen roles administrativos. Asignar las licencias necesarias únicamente al usuario piloto.
3. En Intune, Devices > Enrollment > Windows > Automatic Enrollment, configurar MDM user scope **Some**, seleccionando exclusivamente el grupo piloto de usuarios. Comprobar que no hay solapamiento MAM. No seleccionar All. La inscripción automática requiere la licencia Entra Premium y MDM correspondiente.
4. En JPM-MDM1 (nunca en el anfitrión), confirmar que no está unido a otro dominio. En Configuración > Cuentas > Acceso al trabajo o escuela, elegir unión a Microsoft Entra ID con la identidad de prueba. Revisar organización y finalizar; no confundir registro personal con unión del dispositivo.
5. Comprobar el objeto de dispositivo en Entra y el registro en Intune, comparando el ID de Entra del dispositivo (no el ID propio del objeto Intune) y una comunicación reciente. Confirmar pertenencia al grupo piloto de dispositivos y ausencia de otros dispositivos.
6. Ejecutar el diagnóstico local siguiente, antes de aplicar directivas.

### Diagnóstico de solo lectura

Requisitos: Node.js 22+, repositorio en la VM piloto. Ejecutar como usuario interactivo del piloto. El ID esperado se obtiene previamente del portal autorizado; no se imprime ni se publica la captura.

```powershell
if ($env:COMPUTERNAME -ne 'JPM-MDM1') { throw 'Solo la VM piloto' }
$env:JPM_EXPECTED_TENANT = Read-Host 'ID del tenant personal de laboratorio'
try {
    $capture = & dsregcmd.exe /status
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo consultar el estado' }
    $capture | node projects/identity-access-lab/device-readiness.cjs
} finally {
    Remove-Item Env:JPM_EXPECTED_TENANT -ErrorAction SilentlyContinue
    Remove-Variable capture -ErrorAction SilentlyContinue
}
```

El diagnóstico solo lee la captura y muestra estados normalizados; rechaza otro dispositivo, otro tenant, estados incompatibles, unión AD DS y errores de autenticación. La presencia de MDM URLs indica configuración de descubrimiento, no demuestra inscripción. Incluso con ENTRA_JOIN_MATCHED, Intune y cumplimiento se devuelven como UNVERIFIED. Las capturas sintéticas no prueban compatibilidad con todas las versiones/localizaciones de Windows; contrastar manualmente si faltan campos. No compartir la salida bruta de dsregcmd.

```bash
node --test projects/identity-access-lab/device-readiness.test.cjs
```

## 3. Directivas piloto

Aplicar únicamente al grupo JPM-MDM-Pilot-Devices después de comprobar que contiene un solo dispositivo. Crear perfiles sin asignación primero y revisar las asignaciones existentes para evitar conflictos. No usar All devices, All users ni Conditional Access obligatorio durante esta fase.

| Política | Configuración propuesta | Evidencia |
| --- | --- | --- |
| JPM-MDM-Lock | Windows Settings Catalog: Interactive Logon: Machine inactivity limit = 300 segundos, o perfil personalizado CSP entero con la URI indicada abajo (no ambos) | Perfil aplicado y bloqueo observado tras inactividad |
| JPM-MDM-Compliance | Windows 10 and later: exigir firewall y antivirus; añadir Secure Boot y BitLocker solamente tras confirmar vTPM, recuperación y estado del equipo | Estado de cada ajuste en Intune y comprobación local |
| JPM-MDM-Update | Diseñar anillo piloto separado; documentar plazos y experiencia de reinicio antes de asignarlo | Estado, actualización observada y registro de reinicio |

URI oficial para la directiva de bloqueo:

```
./Device/Vendor/MSFT/Policy/Config/LocalPoliciesSecurityOptions/InteractiveLogon_MachineInactivityLimit
```

Tipo Integer, valor 300. En la VM comprobar antes y después, sincronizar desde Acceso al trabajo o escuela > Información > Sincronizar y esperar el informe de Intune. No desactivar Defender, firewall o cifrado para fabricar un fallo. Para diagnosticar incumplimiento usar estados observados o datos sintéticos, sin disminuir seguridad.

## 4. Criterios de aceptación y reversión

Registrar cada prueba como pendiente hasta obtener evidencia independiente:

- Entra join: contexto, equipo y autenticación correctos.
- Intune: registro gestionado, ID Entra coincidente y comunicación reciente.
- Alcance: un dispositivo, un usuario dedicado, cero equipos fuera del piloto.
- Configuración: bloqueo de 300 segundos en el informe y observado en sesión.
- Compliance: controles evaluados en el portal y estado coherente local.
- Recuperación: retirar solo asignaciones específicas del piloto; comprobar retiradas y efectos persistentes. No asumir que desasignar un perfil revierte todos los ajustes. Revisar localmente y gestionar cualquier recuperación de BitLocker antes de desconectar.
- Desinscripción: confirmar la identidad exacta de la VM, retirar la gestión de forma controlada y limpiar objetos de prueba en Intune y Entra tras verificar que ya no se necesitan. No usar Wipe ni acciones masivas; no eliminar la cuenta administradora ni el tenant.
- Coste: comprobar licencias, fecha de expiración/renovación y recursos vinculados antes del cierre.

## 5. Híbrido: segunda práctica, no desplegada

No conectar JPM-DC1 ni el switch privado actual a Internet. Para probar sincronización, diseñar un segundo bosque desechable separado, una VM miembro de sincronización soportada, DNS interno y salida HTTPS controlada conforme a requisitos oficiales. No abrir LDAP/SMB/RDP entrantes a Internet. Usar solo un tenant personal dedicado y una OU piloto nueva, con un usuario ficticio no privilegiado; excluir administradores, objetos fuera de la OU y todas las cuentas reales.

El sufijo local .test no es un dominio verificado del tenant: planificar antes el UPN de inicio de sesión cloud (dominio inicial onmicrosoft.com o dominio realmente verificado) y revisar colisiones. No cambiar UPN del laboratorio existente.

Entra Connect Sync: usar instalación personalizada y filtrado por OU; revisar prerrequisitos, configuración y permisos de las cuentas de conectores. Iniciar exclusivamente en modo staging, que permite examinar importaciones y sincronización sin exportar al AD/Entra. No activar writeback, federación, sincronización de contraseñas activa ni hybrid join en esta etapa. Staging no significa que la instalación o la conexión a Entra no tenga efectos; requiere entorno separado y autorizado.

Antes de considerar exportaciones: comprobar el ámbito exacto, revisar todos los cambios pendientes en Synchronization Service Manager, exigir cero borrados y cero objetos externos al piloto, revisar protección contra eliminaciones accidentales y mantener staging si aparece cualquier discrepancia. No habilitar exportación automáticamente. Práctica posterior: validar el objeto sincronizado, UPN y estado de autenticación de forma independiente, y diseñar el ciclo de retirada antes de cambiar el ámbito de filtrado.

Referencias oficiales:
- [Plan de Microsoft Entra join](https://learn.microsoft.com/en-us/entra/identity/devices/device-join-plan)
- [Inscripción automática](https://learn.microsoft.com/en-us/intune/device-enrollment/windows/quickstart-automatic-mdm)
- [Interpretación de dsregcmd](https://learn.microsoft.com/en-us/entra/identity/devices/troubleshoot-device-dsregcmd)
- [CSP de opciones de seguridad](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-localpoliciessecurityoptions)
- [Cumplimiento Windows](https://learn.microsoft.com/en-us/intune/device-security/compliance/ref-windows-settings)
- [Entra Connect personalizado y staging](https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/how-to-connect-install-custom)
- [Filtrado por OU](https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/how-to-connect-sync-configure-filtering)
- [UPN y sufijos verificados](https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/plan-connect-userprincipalname)
