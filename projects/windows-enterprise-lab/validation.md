# Estado y evidencias del laboratorio empresarial Windows

Fecha de diseño y primera validación en Hyper-V: 23/12/2026. Entorno ficticio, sin datos reales. Las evidencias de ejecución proceden de capturas de consola y de resultados comunicados por el operador en las VMs; no de CI. No se publican credenciales, identificadores de sesión ni capturas completas.

| Control | Estado al 23/12/2026 | Evidencia y límites |
| --- | --- | --- |
| Manifiesto y modelo Node | Pruebas offline en CI | No evalúan autorización real |
| Guardia PowerShell | Pruebas offline y comprobación real | La guardia detuvo el provisioning de archivos mientras el nombre activo no coincidía; tras reiniciar, el hostname correcto permitió continuar |
| Infraestructura | Desplegada y aislamiento del switch comprobado | Get-VMSwitch: JPM-LAB Private, AllowManagementOS False; Get-VMNetworkAdapter: las tres VMs conectadas a JPM-LAB, estado OK. No es una auditoría de todas las rutas o del firewall |
| Bosque y DNS | Promoción completada; A y SRV comprobados | Install-ADDSForest informó Success; desde JPM-CL1 los registros A resuelven DC1 a 192.168.77.10 y FS1 a 192.168.77.20; SRV LDAP del DC apunta a DC1:389. No se conserva informe completo de dcdiag |
| Directorio | Fixture operativo; inspección final comunicada | 4 OUs, 2 grupos y 3 cuentas ficticias; los grupos aparecen en la ACL SMB. Se adaptó la comprobación de Domain Users al idioma del servidor mediante SID |
| Unión y GPO | Aplicación confirmada en JPM-CL1 | gpresult muestra JPM-Lab-Workstation-Lock aplicada desde JPM-DC1.jpm-lab.test; InactivityTimeoutSecs = 300. El operador confirmó bloqueo efectivo de la sesión a los cinco minutos sin interacción; no se conserva captura del bloqueo |
| Recurso SMB y ACL | Configuración validada | Script devolvió PASS para NTFS de la raíz y SMB; Get-SmbShareAccess mostró Administradores Full, LAB-Helpdesk Change y LAB-Observability Read. No equivale a auditoría de todos los archivos descendientes |
| Acceso efectivo | Superado para los casos ejecutados | whoami confirmó las tres identidades. lab-ana creó y eliminó prueba-ana.txt; lab-luis leyó nota.txt y recibió UnauthorizedAccessException al crear un archivo; lab-guest recibió PermissionDenied al enumerar el recurso. No es una auditoría de accesos efectivos para todos los objetos o de todas las operaciones posibles |
| Observabilidad e incidencia simulada | Superada | Desde JPM-CL1: A DC1 y FS1, SRV LDAP, TCP 389 y TCP 445 correctos. Desconexión exclusiva de la NIC FS1: SMB antes True, durante False, LDAP durante True, SMB recuperado True tras reconexión. ICMP no respondió; no se modificó firewall para habilitarlo |
| Restauración | Superada | Operador comunicó dos comparaciones SHA-256 iguales para nota.txt e inventario.txt tras restauración; no se registraron valores hexadecimales |
| Corrupción | Superada | Captura: ValueError: backup verification failed en una copia alterada; después PASS: verify: 2 files verified en el backup sano |
| Seguridad y limpieza | Cuentas deshabilitadas y switch privado confirmados | Captura de Get-ADUser: Enabled False para lab-ana, lab-luis y lab-guest tras las pruebas. Apagado final de las VMs no confirmado; mantenerlas apagadas cuando no se utilicen |

## Lecciones de despliegue

- Una IP recién configurada puede no estar disponible de inmediato. Verificar AddressState y DNS antes de unir al dominio.
- El nombre pendiente del servidor y el nombre activo pueden diferir hasta reiniciar. La guardia de host evitó aplicar ACL en un estado no esperado; se corrigió reiniciando la VM, sin relajar la guardia.
- En sistemas en español el nombre del grupo predeterminado Domain Users está localizado. Resolver el grupo por su RID conocido 513 evita depender del idioma.
- La política se desplegó con Set-GPRegistryValue, asociando el DWORD InactivityTimeoutSecs (300) a la GPO de Workstations. El valor y la aplicación fueron comprobados; el operador confirmó el bloqueo a los cinco minutos. No se editó la política de dominio por defecto.
- Para evitar acceso de red desde el host, se utilizó temporalmente el servicio de integración Hyper-V de copia de archivos, restaurando su estado anterior tras la transferencia. Python se ejecutó en JPM-FS1 desde un paquete portable oficial.

## Alcance del cierre

Las funciones principales y los casos de aceptación ejecutados están validados el 23/12/2026 en el laboratorio real (Hyper-V). Quedan fuera una auditoría de seguridad completa, el informe completo de dcdiag, una recuperación del sistema/AD DS, alta disponibilidad y la confirmación del apagado final. No se desplegó Azure.

CI no dispone de las tres VMs ni ejecuta los scripts de despliegue. Los resultados históricos del laboratorio de backup individual no son resultados de esta nueva topología. El backup de dos textos en el mismo disco es didáctico, no una copia del sistema, de ACL ni una estrategia de recuperación ante pérdida física.
