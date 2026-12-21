# Plan de validación

**Estado: ejecución inicial validada visualmente en Windows 11 Pro; pruebas de generación de informes y seguridad de escritura pendientes.**

## Pruebas previstas

- [x] Ejecutar sin parámetros en Windows PowerShell 5.1 (captura aportada por el autor, 21/12/2026).
- [x] Confirmar que se muestran datos del sistema operativo y RAM.
- [x] Confirmar que se muestra espacio total y libre en unidades locales (sin contraste independiente de cifras).
- [x] Revisar el estado de Microsoft Defender o el aviso de no disponibilidad.
- [x] Verificar que la consulta de eventos funciona o presenta un aviso controlado.
- [ ] Ejecutar con `-ReportPath` y comprobar que el archivo contiene el informe.
- [ ] Verificar que una ruta existente no se sobrescribe.
- [ ] Confirmar que no se modifica configuración del equipo.
- [x] Publicar un resumen de resultados anonimizado.

## Criterios de aceptación

La herramienta finaliza sin errores no controlados, muestra información comprensible, no necesita credenciales y no escribe archivos salvo petición explícita.

**Nota:** publicar código en GitHub no equivale a haberlo probado en un entorno real.

## Evidencia de ejecución real — 21/12/2026

El autor compartió una captura de la ejecución de `Get-SystemHealth.ps1` en Windows PowerShell. El proceso mostró las cuatro secciones previstas y terminó con el mensaje `Diagnostico finalizado.` sin errores visibles.

| Apartado | Resultado observado, anonimizado |
| --- | --- |
| Sistema operativo | Windows 11 Pro; versión y compilación disponibles |
| Memoria | Aproximadamente 32 GB detectados |
| Disco local | Se muestran capacidad, espacio libre y porcentaje |
| Microsoft Defender | Antivirus y protección en tiempo real habilitados; fecha de firmas mostrada |
| Eventos del sistema | Registros Warning/Error consultados; fuentes WindowsUpdateClient, DistributedCOM y Service Control Manager |

**Limitaciones:** no se verificó independientemente la exactitud de las cifras ni se probó la exportación del informe, el control de sobrescritura o todos los escenarios de error. Los eventos requieren analizar sus mensajes y contexto antes de inferir una causa. No se publica la captura ni identificadores locales.
