# Plan de validación

**Estado: pendiente de ejecutar en Windows.**

## Pruebas previstas

- [ ] Ejecutar sin parámetros en Windows PowerShell 5.1.
- [ ] Confirmar que se muestran datos del sistema operativo y RAM.
- [ ] Confirmar el cálculo del espacio libre en unidades locales.
- [ ] Revisar el estado de Microsoft Defender o el aviso de no disponibilidad.
- [ ] Verificar que la consulta de eventos funciona o presenta un aviso controlado.
- [ ] Ejecutar con `-ReportPath` y comprobar que el archivo contiene el informe.
- [ ] Verificar que una ruta existente no se sobrescribe.
- [ ] Confirmar que no se modifica configuración del equipo.
- [ ] Publicar un resumen de resultados anonimizado.

## Criterios de aceptación

La herramienta finaliza sin errores no controlados, muestra información comprensible, no necesita credenciales y no escribe archivos salvo petición explícita.

**Nota:** publicar código en GitHub no equivale a haberlo probado en un entorno real.
