# Estado y evidencias del laboratorio empresarial Windows

Fecha de diseño: 23/12/2026. Entorno ficticio, sin datos reales.

| Control | Estado / resultado esperado | Evidencia a registrar |
| --- | --- | --- |
| Manifiesto y modelo Node | Pruebas offline en CI; no evalúan autorización real | Resultado Node |
| Guardia PowerShell | Pruebas Pester con objetos sintéticos; análisis estático | CI |
| Bosque y DNS | Pendiente: zona y SRV correctos | Captura/informe sanitizado |
| Directorio | Pendiente: 4 OUs, 2 grupos, 3 cuentas deshabilitadas y 2 membresías | Inspección: cero faltantes |
| Unión y GPO | Pendiente: cliente unido, GPO en Workstations y bloqueo 300 s | gpresult y prueba real |
| Recurso SMB y ACL | Pendiente: configuración prevista e inspección sin cambios | Salida de script y ACL |
| Acceso efectivo | Pendiente: lectura/escritura, solo lectura y denegación | Resultado de cada cuenta |
| Observabilidad | Pendiente: 5 probes y recuperación TCP tras desconexión de FS | Salida y fecha |
| Restauración | Pendiente: dos SHA-256 coincidentes y corrupción rechazada | Hashes de textos ficticios |
| Seguridad y limpieza | Pendiente: cuentas deshabilitadas, red privada y VMs apagadas | Checklist |

CI no dispone de las tres VMs ni ejecuta los scripts de despliegue. Los resultados históricos del laboratorio de backup individual no son resultados de esta nueva topología.
