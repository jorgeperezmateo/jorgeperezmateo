# Demostración: diagnóstico de Windows

> **Salida sintética, no obtenida de un equipo real.** Sirve para explicar cómo interpretar el informe del script [Get-SystemHealth.ps1](../scripts/Get-SystemHealth.ps1). No constituye una prueba de ejecución.

## Ejemplo de informe

```text
Windows IT Automation Toolkit | System Health v0.1
Fecha local: 2026-12-20 10:30:00
Modo: solo diagnostico, sin cambios de configuracion.

=== Sistema operativo ===
Windows: Microsoft Windows 11 Pro
Version: 10.0.26100
Compilacion: 26100
Ultimo arranque: 20/12/2026 08:15:00
RAM total (GB): 16

=== Unidades locales ===
C: Total: 476.00 GB | Libre: 120.00 GB (25.2%)

=== Microsoft Defender ===
Antivirus habilitado: True
Proteccion en tiempo real: True
Antivirus actualizado: 20/12/2026 08:00:00
Motor: 1.1.25000.1

=== Eventos recientes del sistema (Warning / Error) ===
19/12/2026 17:20 | ID 1001 | Error | Microsoft-Windows-WER-SystemErrorReporting
```

Los valores son inventados para la demostración. El evento mostrado tiene nivel **Error**, coherente con el filtro del script real, que consulta los niveles Error (2) y Warning (3). La presencia de un evento por sí sola no demuestra la causa de una incidencia.

## Cómo interpretar los datos

| Señal | Interpretación | Acción prudente |
| --- | --- | --- |
| Espacio libre 25,2 % | No indica por sí solo falta de espacio | Comparar con el consumo y los requisitos de las aplicaciones |
| Defender habilitado | Estado puntual positivo | Revisar fecha de firmas y política corporativa |
| Evento de error | Pista, no diagnóstico concluyente | Correlacionar hora, proveedor y síntomas |
| Último arranque | Contexto temporal | Preguntar si hubo reinicios inesperados |

## Demostración reproducible

1. Revisar el [código fuente](../scripts/Get-SystemHealth.ps1) antes de ejecutarlo.
2. En un Windows propio o autorizado, ejecutar el script desde PowerShell.
3. Guardar un informe **solo si se necesita** usando `-ReportPath` con una ruta nueva.
4. Anonimizar nombres, rutas, IP y eventos antes de compartir resultados.
5. Contrastar el informe con el Administrador de tareas, Seguridad de Windows y Visor de eventos.

**Estado:** demostración documental publicada; validación funcional en Windows pendiente.
