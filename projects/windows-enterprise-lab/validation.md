# Estado y evidencias del laboratorio empresarial Windows

Fecha de diseño y primera validación en Hyper-V: 23/12/2026. Entorno ficticio, sin datos reales. Las evidencias de ejecución proceden de capturas de consola y de resultados comunicados por el operador en las VMs; no de CI. No se publican credenciales, identificadores de sesión ni capturas completas.

| Control | Estado al 23/12/2026 | Evidencia y límites |
| --- | --- | --- |
| Manifiesto y modelo Node | Pruebas offline en CI | No evalúan autorización real |
| Guardia PowerShell | Pruebas offline y comprobación real | La guardia detuvo el provisioning de archivos mientras el nombre activo no coincidía; tras reiniciar, el hostname correcto permitió continuar |
| Infraestructura | Desplegada | Tres VMs Hyper-V: JPM-DC1, JPM-FS1 y JPM-CL1; red privada prevista JPM-LAB y direccionamiento estático |
| Bosque y DNS | Promoción completada; resolución A comprobada | Install-ADDSForest informó Success. Desde JPM-CL1 se resolvió jpm-dc1.jpm-lab.test a 192.168.77.10. Informe completo dcdiag y SRV no conservados |
| Directorio | Fixture operativo; inspección final comunicada | 4 OUs, 2 grupos y 3 cuentas ficticias; los grupos aparecen en la ACL SMB. Se adaptó la comprobación de Domain Users al idioma del servidor mediante SID |
| Unión y GPO | Aplicación confirmada en JPM-CL1 | gpresult muestra JPM-Lab-Workstation-Lock aplicada desde JPM-DC1.jpm-lab.test; InactivityTimeoutSecs = 300. Falta evidencia del bloqueo físico por inactividad |
| Recurso SMB y ACL | Configuración validada | Script devolvió PASS para NTFS de la raíz y SMB; Get-SmbShareAccess mostró Administradores Full, LAB-Helpdesk Change y LAB-Observability Read. No equivale a auditoría de todos los archivos descendientes |
| Acceso efectivo | Parcialmente verificado | Como lab-luis, whoami confirmó la identidad, se leyó nota.txt y New-Item devolvió UnauthorizedAccessException. Existen los dos textos ficticios; no se conserva evidencia individual de escritura con lab-ana ni de rechazo con lab-guest |
| Observabilidad | Parcial | Resolución A del DC y acceso SMB comprobados por uso real; faltan salida completa de cinco probes y simulación de desconexión/recuperación |
| Restauración | Superada | Operador comunicó dos comparaciones SHA-256 iguales para nota.txt e inventario.txt tras restauración; no se registraron valores hexadecimales |
| Corrupción | Superada | Captura: ValueError: backup verification failed en una copia alterada; después PASS: verify: 2 files verified en el backup sano |
| Seguridad y limpieza | Parcial | Operador confirmó las tres cuentas deshabilitadas tras las pruebas. Apagado final de VMs y comprobación independiente de aislamiento pendientes |

## Lecciones de despliegue

- Una IP recién configurada puede no estar disponible de inmediato. Verificar AddressState y DNS antes de unir al dominio.
- El nombre pendiente del servidor y el nombre activo pueden diferir hasta reiniciar. La guardia de host evitó aplicar ACL en un estado no esperado; se corrigió reiniciando la VM, sin relajar la guardia.
- En sistemas en español el nombre del grupo predeterminado Domain Users está localizado. Resolver el grupo por su RID conocido 513 evita depender del idioma.
- La política se desplegó con Set-GPRegistryValue, asociando el DWORD InactivityTimeoutSecs (300) a la GPO de Workstations. El valor y la aplicación fueron comprobados; no se editó la política de dominio por defecto.
- Para evitar acceso de red desde el host, se utilizó temporalmente el servicio de integración Hyper-V de copia de archivos, restaurando su estado anterior tras la transferencia. Python se ejecutó en JPM-FS1 desde un paquete portable oficial.

CI no dispone de las tres VMs ni ejecuta los scripts de despliegue. Los resultados históricos del laboratorio de backup individual no son resultados de esta nueva topología. El backup de dos textos en el mismo disco es didáctico, no una copia del sistema, de ACL ni una estrategia de recuperación ante pérdida física.
