# Laboratorio empresarial Windows: Active Directory, GPO, archivos y recuperación

[English version](README.en.md)

## Ficha técnica para administración de sistemas

**Objetivo.** Practicar administración de un dominio Windows y continuidad de servicios en un entorno integrado y aislado.

**Arquitectura e implementación.** Tres VMs Hyper-V (DC, servidor de archivos y cliente), AD DS/DNS, GPO, ACL SMB/NTFS, identidades ficticias y restauración de archivos.

**Diagnóstico.** El aprovisionamiento detectó que el nombre activo no coincidía con el esperado. El reinicio aplicó el nombre y permitió continuar sin relajar la guardia. Se simuló además una caída de SMB desconectando la NIC del servidor de archivos.

**Validación.** El 23/12/2026 se comprobaron DNS A/SRV, LDAP, GPO de 300 s, acceso efectivo de tres identidades, caída y recuperación de SMB, y dos archivos restaurados con hashes coincidentes. [Evidencias y alcance](validation.md).

**Seguridad, reproducción y límites.** Red virtual privada, cuentas ficticias, guardias de host y procedimientos detallados más abajo. El CI prueba el modelo offline; faltan alta disponibilidad y restauración completa de AD DS/estado del sistema.


Proyecto personal de infraestructura IT integrada. **Desplegado y validado funcionalmente en Hyper-V (23/12/2026).** Tres VMs aisladas, DNS A/SRV, LDAP y SMB, GPO de bloqueo de cinco minutos, permisos efectivos para tres identidades, caída y recuperación de SMB y restauración de dos archivos con SHA-256 coincidente. Consultar [evidencias y límites](validation.md). El objetivo es demostrar el flujo completo de un entorno pequeño sin tocar equipos de trabajo, datos personales ni Azure. Reutiliza el laboratorio de identidades y el de recuperación del repositorio.

## Arquitectura

    PC anfitrión (no unido al dominio)
          |
      Hipervisor
          |
    Switch virtual privado sin NAT, puente, DHCP ni salida a Internet
          |
          +-- JPM-DC1  192.168.77.10  AD DS + DNS
          +-- JPM-FS1  192.168.77.20  SMB + NTFS + recuperación
          +-- JPM-CL1  192.168.77.30  Cliente + GPO + pruebas

| Máquina | Sistema previsto | vCPU | RAM inicial | Disco dinámico |
| --- | --- | ---: | ---: | ---: |
| JPM-DC1 | Windows Server 2022 o 2025 | 2 | 4 GiB | 60 GiB |
| JPM-FS1 | Windows Server 2022 o 2025 | 2 | 4 GiB | 80 GiB |
| JPM-CL1 | Windows 11 Pro | 2 | 8 GiB | 64 GiB |

Total de RAM asignada: 16 GiB. Un host con 32 GiB puede ser un punto de partida si tiene recursos libres; los tamaños son estimaciones, no medidas de rendimiento. Reservar espacio adicional para snapshots y actualizaciones. Usar medios oficiales y licencias/evaluaciones válidas; no se incluyen imágenes, claves ni credenciales.

Dominio ficticio: jpm-lab.test. NetBIOS: JPM-LAB. Red /24, sin puerta de enlace, DNS de las tres máquinas: 192.168.77.10. No reutilizar subredes de la red habitual. Si existe conflicto de red, no desplegar hasta aislarla. El host NO se une al dominio. Un switch Hyper-V de tipo privado permite comunicación entre VMs sin incluir el host; la alternativa equivalente del hipervisor debe garantizar el mismo aislamiento. No conectar las VMs simultáneamente a red puente y a la red privada. Preparar instaladores, repositorio y Python offline por medio de transferencia apropiado antes de aislar; no descargar software en un DC que se va a exponer.

## Fase 0: validación offline

Desde la raíz del repositorio, con Node.js 22+:

    node projects/windows-enterprise-lab/plan.cjs
    node --test projects/windows-enterprise-lab/plan.test.cjs

Sin llamadas de red, ni AD, ni cambios al equipo. El [manifiesto](manifest.json) y el modelo verifican topología, DNS, roles, permisos previstos y alcance de GPO, así como el fixture preexistente. Las pruebas Pester de la guardia de host se ejecutan sin crear recursos reales.

## Fase 1: preparar el bosque y el DNS

1. Crear las tres VMs, conectarlas únicamente al switch privado y asignar los nombres indicados. Configurar IPv4 estática /24 y DNS interno en cada una. No configurar gateway. Usar snapshots/checkpoints anteriores a los cambios. En el DC el DNS será operativo después de promoverlo.
2. En la consola elevada de **JPM-DC1** únicamente, instalar AD DS y DNS mediante Server Manager y promover a bosque nuevo. Alternativa PowerShell (solo en esa VM):

    Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
    Install-ADDSForest -DomainName 'jpm-lab.test' -DomainNetbiosName 'JPM-LAB' -InstallDns

Introducir la contraseña DSRM en el prompt sin registrarla. La promoción puede reiniciar la VM. No usar parámetros que omitan comprobaciones ni aplicar sobre un bosque existente.

3. Después del reinicio, comprobar:

    Get-ADDomain -Identity 'jpm-lab.test'
    Get-ADForest -Identity 'jpm-lab.test'
    Get-DnsServerZone
    dcdiag /test:dns

Confirmar la zona del dominio, el registro A propio y los registros SRV de búsqueda de DC. Si algún resultado falla, no seguir.

4. Reutilizar [Initialize-LabDirectory.ps1](../identity-access-lab/Initialize-LabDirectory.ps1), desde su carpeta:

    .\Initialize-LabDirectory.ps1
    .\Initialize-LabDirectory.ps1 -Apply -WhatIf
    .\Initialize-LabDirectory.ps1 -Apply -Confirm
    .\Initialize-LabDirectory.ps1

El script crea únicamente el fixture ficticio: OU JPM-Lab con Users, Groups y Workstations, tres cuentas deshabilitadas y dos grupos con membresías revisadas. La última inspección debe indicar cero elementos faltantes. Inspeccionar que no haya grupos anidados o usuarios privilegiados.

## Fase 2: unir las máquinas y aplicar una GPO

En JPM-FS1 y JPM-CL1 comprobar primero DNS y hora. Usar la interfaz de sistema para unirlas al dominio jpm-lab.test con una identidad autorizada de unión de equipos, o el administrador del bosque de prueba únicamente si es necesario. Proporcionar la contraseña interactivamente; no crearla en un script. Reiniciar solo las VMs. Comprobar el nombre y pertenencia:

    Get-CimInstance Win32_ComputerSystem | Select-Object Name,Domain,PartOfDomain,DomainRole

En AD Users and Computers mover exclusivamente el objeto de equipo JPM-CL1 a OU=Workstations,OU=JPM-Lab,DC=jpm-lab,DC=test. No mover el controlador ni el servidor de archivos a esa OU.

En Group Policy Management del DC, crear la GPO JPM-Lab-Workstation-Lock, inicialmente sin enlazar. En Configuración del equipo > Directivas > Configuración de Windows > Configuración de seguridad > Directivas locales > Opciones de seguridad, activar **Inicio de sesión interactivo: límite de inactividad del equipo**, 300 segundos. Vincular solo a la OU Workstations. No editar Default Domain Policy ni enlazar a la raíz del dominio.

Alternativa utilizada en el despliegue: configurar el DWORD InactivityTimeoutSecs = 300 mediante Set-GPRegistryValue en `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System` dentro de la GPO y enlazarla solo a Workstations. Verificar tanto su aplicación como el bloqueo real; no dar ambos por equivalentes.

En JPM-CL1, con consola elevada dentro de la VM:

    gpupdate /force
    gpresult /scope computer /r

Verificar que aparece JPM-Lab-Workstation-Lock y comprobar bloqueo por inactividad real. Registrar únicamente el nombre ficticio de la política y el resultado. Si no se aplica, revisar alcance, grupo de seguridad/lectura de política, DNS y logs de GroupPolicy; no debilitar políticas de seguridad.

## Fase 3: servidor de archivos seguro

En JPM-FS1, asegurarse de que el rol File Server / servicio SMB está disponible. Habilitar la regla predefinida SMB-In solo para el perfil de dominio y el alcance de la red privada de laboratorio si es necesario. No desactivar el firewall ni habilitar SMBv1. Mantener el host fuera de la red.

La matriz esperada para la raíz compartida es:

| Identidad/grupo | Permiso SMB | NTFS | Resultado esperado |
| --- | --- | --- | --- |
| Administradores locales | Full | FullControl | Administrar |
| SYSTEM | No acceso remoto explícito | FullControl | Operación local |
| LAB-Helpdesk (lab-ana) | Change | Modify | Leer y escribir |
| LAB-Observability (lab-luis) | Read | ReadAndExecute | Leer, no escribir |
| lab-guest (ningún grupo anterior) | Sin concesión | Sin concesión | Acceso rechazado |

La matriz describe la configuración prevista. Las pruebas efectivas realizadas y pendientes se detallan en [validation.md](validation.md). Las cuentas del fixture están deshabilitadas inicialmente.

Desde PowerShell elevado en JPM-FS1, ejecutar:

    .\Initialize-LabFileServer.ps1
    .\Initialize-LabFileServer.ps1 -Apply -WhatIf
    .\Initialize-LabFileServer.ps1 -Apply -Confirm
    .\Initialize-LabFileServer.ps1

Crea exclusivamente C:\JPM-Lab-TeamData y el recurso JPM-TeamData con cifrado SMB y enumeración basada en acceso. Los permisos NTFS de la raíz se definen mediante SID; los permisos SMB se asignan explícitamente. Requiere el servidor unido al dominio exacto y los grupos existentes. Sin Apply no cambia nada; con WhatIf no crea recursos. Si recurso y carpeta ya existen, compara su configuración y no escribe. Ante colisión, ruta enlazada, drift o creación parcial, detiene el proceso; revisar y restaurar el snapshot en lugar de sobrescribir. El control de nombre/dominio/rol es una salvaguarda adicional, no demuestra que la VM esté aislada. No ejecutar en equipos reales.

### Acceso efectivo

En el DC, tras confirmar las membresías, habilitar temporalmente lab-ana, lab-luis y lab-guest con contraseñas de prueba diferentes introducidas por la interfaz de AD, conservando las membresías no privilegiadas. No publicar contraseñas ni usar cuentas profesionales.

En JPM-CL1, iniciar sesión con cada identidad por separado (cerrar sesión entre pruebas para evitar conexiones SMB almacenadas). El recurso es:

    \\jpm-fs1.jpm-lab.test\JPM-TeamData

1. Como lab-ana, crear dos textos ficticios (ejemplo: nota.txt y inventario.txt) y comprobar lectura y modificación.
2. Como lab-luis, abrir ambos archivos y comprobar que la creación de un archivo nuevo falla por acceso denegado. No sobrescribir los existentes.
3. Como lab-guest, comprobar que abrir el recurso falla por falta de permisos; distinguir error de autorización de fallo de DNS o conectividad.
4. Si algún resultado difiere, revisar token, membresías, ACL SMB y NTFS. No añadir Everyone ni relajar el firewall para hacer que pase.
5. Cerrar sesión y deshabilitar nuevamente las tres cuentas en el DC. No introducir contraseñas en el repo.

## Fase 4: observabilidad y diagnóstico

Desde JPM-CL1:

    .\Test-LabServices.ps1

Comprobaciones de DNS A para DC/FS, SRV de localización del controlador, puerto TCP 389 y puerto TCP 445. Son pruebas de conectividad de solo lectura y no sustituyen inicio de sesión, GPO o autorización. Una avería simulada puede realizarse desconectando únicamente la NIC virtual del archivo-server desde el hipervisor; registrar que SMB falla y que se recupera al reconectarla. No hacer el ejercicio mientras haya escrituras o backup en curso. No confundir un puerto abierto con un servicio sano.

## Fase 5: recuperación de archivos

En JPM-FS1 y con Python 3.12+ autorizado, utilizar exclusivamente los dos textos ficticios creados durante el ejercicio. Cerrar sesiones de escritura; verificar que no hay usuarios modificando el origen. Reutilizar el programa del [laboratorio de recuperación](../backup-recovery-lab/README.md). Desde la carpeta de ese proyecto en la VM:

    python backup.py backup 'C:\JPM-Lab-TeamData' 'C:\JPM-Lab-Backup'
    python backup.py verify 'C:\JPM-Lab-Backup'
    python backup.py restore 'C:\JPM-Lab-Backup' 'C:\JPM-Lab-Restore'

Cada destino debe ser inexistente antes de ejecutar; no borrar destinos previos para forzar la prueba. Para cada uno de los dos archivos, comparar de forma independiente los hashes SHA-256 del original y restaurado con Get-FileHash. Esperar igualdad en ambos. [Prueba de corrupción y límites](../backup-recovery-lab/README.md#validación-local-22122026): repetir sobre una copia separada y verificar que se rechaza; nunca adulterar el backup sano. No sustituir el recurso compartido original con el contenido restaurado.

La herramienta comprueba bytes, no ACL, metadatos ni estado del sistema; no recupera AD DS ni SYSVOL. El ejemplo de backup en el mismo disco es didáctico, no una estrategia frente a pérdida física/ransomware. Un backup de Windows Server/estado del sistema y su restauración con otro soporte sería una fase posterior. Snapshots no son backups independientes.

## Criterios de aceptación y evidencia

Registrar resultados reales en [validation.md](validation.md) solo después de ejecutar cada prueba. No copiar datos privados, identificadores reales ni comandos con credenciales. Ante fallo, inspección y snapshot antes de reintentar; el laboratorio no incluye borrados automatizados. Apagar VMs al terminar. No declarar un entorno empresarial funcional hasta superar las fases reales.

Referencias oficiales: [despliegue de bosque AD DS](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/deploy/install-a-new-windows-server-2012-active-directory-forest--level-200-), [New-SmbShare](https://learn.microsoft.com/en-us/powershell/module/smbshare/new-smbshare?view=windowsserver2022-ps).
