# Piloto de Microsoft Intune y diseño híbrido

Estado: piloto cloud-only validado en una VM Windows 11. Se verificaron inscripción manual, cumplimiento, bloqueo y despliegue de PowerToys. Véase [evidencia](validation.md). La fase híbrida continúa sin desplegar.

## 1. Arquitectura del piloto

| Componente | Diseño |
| --- | --- |
| Tenant | Entorno de pruebas dedicado, nunca el del trabajo |
| Cliente | VM piloto, VM desechable Windows 11 Pro/Enterprise con licencia autorizada, generación 2, Secure Boot y vTPM |
| Red | Salida a Internet mediante red virtual separada; sin conexión al switch privado del laboratorio local ni exposición entrante |
| Identidad | Usuario ficticio sin rol administrativo, con licencias adecuadas |
| Grupos | Grupo de usuarios (un usuario de prueba) y grupo de dispositivos (una sola VM tras verificarla) |
| Exclusiones | Host físico, servidores y clientes del laboratorio local, usuarios reales y grupos globales |

Antes de comenzar: verificar espacio libre, copia de configuración del laboratorio, soporte de versión Windows, licencia y coste/renovación. No activar automáticamente una prueba comercial. Mantener acceso de recuperación local de la nueva VM, no reutilizar contraseñas ni publicar claves BitLocker. No usar checkpoints como sustituto de backups ni revertir una VM inscrita sin revisar su identidad cloud.

### Preparar la VM (guía reproducible; VM piloto creada)

Desde PowerShell elevado en el host Hyper-V, inspeccionar espacio libre y las ISO existentes, y elegir una ISO de Windows 11 cliente autorizada, no Windows Server. Los comandos siguientes solo preparan una VM nueva y no instalan ni activan Windows. Detenerse si el equipo, destino o switch no coincide.

```powershell
Get-VM | Format-Table Name, State
Get-VMSwitch | Format-Table Name, SwitchType
Get-ChildItem (Read-Host 'Ruta de las ISO autorizadas') -Filter *.iso
Get-PSDrive C
```

Crear en Hyper-V Manager una VM independiente de generación 2, con 4 GB de RAM inicial, 4 procesadores virtuales, disco dinámico de 80 GB y Secure Boot (Microsoft Windows) y vTPM habilitados. Usar Default Switch si existe y permite salida a Internet; no cambiar el switch privado del laboratorio local ni sus adaptadores. Confirmar al menos 90 GB de espacio libre y memoria suficiente antes de iniciar. No conectar carpetas o archivos del host. Instalar Windows 11 Pro/Enterprise con licencia autorizada y cuenta local de recuperación; asignar un nombre de laboratorio y verificarlo antes de inscribir. Completar la autenticación del usuario cloud manualmente dentro de la VM.

## 2. Entra ID e inscripción MDM

En el piloto real se completó la unión cloud-only durante la configuración inicial de Windows con una cuenta de prueba. Después se realizó la inscripción manual desde Acceso al trabajo o escuela > Inscribirse solo en la administración de dispositivos. Cuando no se detectó automáticamente el servidor MDM, se indicó el endpoint público de Microsoft `enrollment.manage.microsoft.com`. Se verificó la comunicación en Configuración y en Intune. No se demostró inscripción automática.

Solo cuando exista un tenant de laboratorio autorizado con licencias vigentes:

1. Abrir [Microsoft Entra](https://entra.microsoft.com/) e [Intune](https://intune.microsoft.com/), verificar tenant y cuenta.
2. Crear el usuario ficticio y el grupo piloto de usuarios; comprobar que no tienen roles administrativos. Asignar las licencias necesarias únicamente al usuario piloto.
3. Solo si se verifica una licencia Entra P1/P2 apropiada, en Intune, Devices > Enrollment > Windows > Automatic Enrollment, configurar MDM user scope **Some**, seleccionando exclusivamente el grupo piloto de usuarios. Comprobar que no hay solapamiento MAM. No seleccionar All. La inscripción automática requiere la licencia Entra Premium y MDM correspondiente.
4. Sin Entra Premium, no activar automáticamente otra evaluación ni asumir unión automática: valorar la inscripción manual de un dispositivo de prueba (Company Portal/registro BYOD) y documentar que Entra registered no equivale a Entra joined. Si se usa esta vía, el diagnóstico de unión de abajo no es criterio de éxito. Para la vía de unión Entra con licencia adecuada, en VM piloto (nunca en el anfitrión), confirmar que no está unido a otro dominio. En Configuración > Cuentas > Acceso al trabajo o escuela, elegir unión a Microsoft Entra ID con la identidad de prueba. Revisar organización y finalizar; no confundir registro personal con unión del dispositivo.
5. Comprobar el objeto de dispositivo en Entra y el registro en Intune, comparando el ID de Entra del dispositivo (no el ID propio del objeto Intune) y una comunicación reciente. Confirmar pertenencia al grupo piloto de dispositivos y ausencia de otros dispositivos.
6. Ejecutar el diagnóstico local siguiente, antes de aplicar directivas.

### Diagnóstico de solo lectura

Requisitos: Node.js 22+, repositorio en la VM piloto. Ejecutar como usuario interactivo del piloto. El ID esperado se obtiene previamente del portal autorizado; no se imprime ni se publica la captura.

Verificar primero que el nombre de equipo coincide con la fixture de laboratorio definida por el diagnóstico y que se está dentro de la VM, nunca en el host. Obtener el identificador de tenant autorizado de forma interactiva en una variable de entorno temporal y eliminarla al terminar. No guardar ni publicar los identificadores.

```powershell
$env:JPM_EXPECTED_TENANT = Read-Host 'ID del tenant de pruebas'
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

El perfil de cumplimiento ya se creó y asignó exclusivamente al grupo de un usuario piloto (grupo piloto de usuarios). La directiva de bloqueo se asignó únicamente al grupo piloto de dispositivos después de comprobar que contiene solo la nueva VM. Revisar las asignaciones existentes para evitar conflictos. No usar All devices, All users ni Conditional Access obligatorio durante esta fase.

| Política | Configuración propuesta | Evidencia |
| --- | --- | --- |
| perfil de bloqueo piloto | Creado en Settings Catalog: Interactive Logon: Machine inactivity limit = 300 segundos, asignado solo al grupo piloto de dispositivos | Informe Correcto y bloqueo observado tras cinco minutos |
| perfil piloto de cumplimiento | Creado para Windows 10/11: exigir firewall y Secure Boot; marca de no conforme inmediata, asignado al único usuario piloto | Perfil y dispositivo Conforme en Intune; auditoría local por ajuste pendiente |
| anillo de actualización piloto | Diseñar anillo piloto separado; documentar plazos y experiencia de reinicio antes de asignarlo | Estado, actualización observada y registro de reinicio |

URI oficial para la directiva de bloqueo:

```
./Device/Vendor/MSFT/Policy/Config/LocalPoliciesSecurityOptions/InteractiveLogon_MachineInactivityLimit
```

Tipo Integer, valor 300. En la VM comprobar antes y después, sincronizar desde Acceso al trabajo o escuela > Información > Sincronizar y esperar el informe de Intune. No desactivar Defender, firewall o cifrado para fabricar un fallo. Para diagnosticar incumplimiento usar estados observados o datos sintéticos, sin disminuir seguridad.

### Aplicación requerida (validada)

Microsoft PowerToys se añadió mediante Microsoft Store (new), con intención Required únicamente para el grupo piloto de dispositivos. El operador observó el lanzamiento automático y el portal mostró Instalado. No se asignó a All devices ni All users.

## 4. Criterios de aceptación y reversión

Registrar cada prueba como pendiente hasta obtener evidencia. Las observaciones del piloto se recogen en [la validación](validation.md); la reversión todavía no se ha ejecutado:

- Entra join: contexto, equipo y autenticación correctos.
- Intune: registro gestionado, ID Entra coincidente y comunicación reciente.
- Alcance: un dispositivo, un usuario dedicado, cero equipos fuera del piloto.
- Configuración: bloqueo de 300 segundos en el informe y observado en sesión.
- Compliance: controles evaluados en el portal y estado coherente local.
- Recuperación: retirar solo asignaciones específicas del piloto; comprobar retiradas y efectos persistentes. No asumir que desasignar un perfil revierte todos los ajustes. Revisar localmente y gestionar cualquier recuperación de BitLocker antes de desconectar.
- Desinscripción: confirmar la identidad exacta de la VM, retirar la gestión de forma controlada y limpiar objetos de prueba en Intune y Entra tras verificar que ya no se necesitan. No usar Wipe ni acciones masivas; no eliminar la cuenta administradora ni el tenant.
- Coste: comprobar licencias, fecha de expiración/renovación y recursos vinculados antes del cierre.

## 5. Híbrido: segunda práctica, no desplegada

No conectar el controlador de dominio existente ni el switch privado a Internet. Para probar sincronización, diseñar un segundo bosque desechable separado, una VM miembro de sincronización soportada, DNS interno y salida HTTPS controlada conforme a requisitos oficiales. No abrir LDAP/SMB/RDP entrantes a Internet. Usar solo un tenant de pruebas dedicado y una OU piloto nueva, con un usuario ficticio no privilegiado; excluir administradores, objetos fuera de la OU y todas las cuentas reales.

El sufijo local .test no es un dominio verificado del tenant: planificar antes el UPN de inicio de sesión cloud (dominio inicial onmicrosoft.com o dominio realmente verificado) y revisar colisiones. No cambiar UPN del laboratorio existente.

Entra Connect Sync: usar instalación personalizada y filtrado por OU; revisar prerrequisitos, configuración y permisos de las cuentas de conectores. Iniciar exclusivamente en modo staging, que permite examinar importaciones y sincronización sin exportar al AD/Entra. No activar writeback, federación, sincronización de contraseñas activa ni hybrid join en esta etapa. Staging no significa que la instalación o la conexión a Entra no tenga efectos; requiere entorno separado y autorizado.

Antes de considerar exportaciones: comprobar el ámbito exacto, revisar todos los cambios pendientes en Synchronization Service Manager, exigir cero borrados y cero objetos externos al piloto, revisar protección contra eliminaciones accidentales y mantener staging si aparece cualquier discrepancia. No habilitar exportación automáticamente. Práctica posterior: validar el objeto sincronizado, UPN y estado de autenticación de forma independiente, y diseñar el ciclo de retirada antes de cambiar el ámbito de filtrado.

Referencias oficiales:
- [Plan de Microsoft Entra join](https://learn.microsoft.com/en-us/entra/identity/devices/device-join-plan)
- [Métodos de inscripción Windows](https://learn.microsoft.com/en-us/intune/device-enrollment/enroll-devices)
- [Inscripción automática](https://learn.microsoft.com/en-us/intune/device-enrollment/windows/quickstart-automatic-mdm)
- [Interpretación de dsregcmd](https://learn.microsoft.com/en-us/entra/identity/devices/troubleshoot-device-dsregcmd)
- [CSP de opciones de seguridad](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-localpoliciessecurityoptions)
- [Cumplimiento Windows](https://learn.microsoft.com/en-us/intune/device-security/compliance/ref-windows-settings)
- [Entra Connect personalizado y staging](https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/how-to-connect-install-custom)
- [Filtrado por OU](https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/how-to-connect-sync-configure-filtering)
- [UPN y sufijos verificados](https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/plan-connect-userprincipalname)
