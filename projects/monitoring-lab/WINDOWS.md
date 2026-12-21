# Monitorización opcional de Windows

Amplía el laboratorio HTTP con métricas del **host Windows real**, no de la VM Linux de Docker Desktop. No instala un servicio, no añade tareas de arranque, no cambia el firewall ni accede a sensores GPU/temperatura.

## Exporter portátil

Desde PowerShell, descargar el ejecutable oficial v0.32.2, verificar su SHA256 y arrancarlo en primer plano:

```powershell
$dir = "$env:LOCALAPPDATA\MonitoringLab"
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$exe = Join-Path $dir 'windows_exporter.exe'
Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/prometheus-community/windows_exporter/releases/download/v0.32.2/windows_exporter-0.32.2-amd64.exe' -OutFile $exe
if ((Get-FileHash $exe -Algorithm SHA256).Hash -ne 'E2F758A1F5A320986AECC80ACBE8AE29E7CFD6C177D41C431BA48BB2CC9FA04F') { throw 'SHA256 incorrecto' }
& $exe --web.listen-address=127.0.0.1:9182 --collectors.enabled=cpu,memory,logical_disk,net,system
```

[Documentación y versiones oficiales](https://github.com/prometheus-community/windows_exporter/tree/v0.32.2). No autorizar reglas de firewall de acceso externo; el proceso escucha solo en loopback. Mantener abierta esta consola.

## Activar la monitorización

Desde otra consola en `projects/monitoring-lab`, con Docker Desktop operativo y la contraseña de Grafana ya definida en el entorno:

```powershell
docker exec monitoring-lab-prometheus-1 wget -qO- -T 5 http://host.docker.internal:9182/health
```

Este endpoint devolvió `{"status":"ok"}` en la prueba de conectividad del equipo del autor. Si no responde, investigar Docker Desktop; no cambiar el exporter a 0.0.0.0 ni abrir el firewall.

```powershell
Copy-Item prometheus/windows-target.example.json prometheus/windows-targets/windows.local.json
docker compose exec -T prometheus promtool check config /etc/prometheus/prometheus.yml
docker compose restart prometheus
```

Si el contenedor no está en marcha, usar `docker compose up -d` con la contraseña de laboratorio definida. El reinicio de Prometheus carga la configuración nueva sin borrar su volumen. En adelante, la detección del archivo JSON se refresca cada 10 segundos.

- Prometheus: [Targets](http://127.0.0.1:19090/targets), trabajo `windows-host` en UP.
- Grafana: [Windows · Recursos del equipo](http://127.0.0.1:13000/d/windows-monitoring). Esperar al menos dos muestras; las tasas usan ventana de dos minutos. Si el dashboard todavía no existe tras actualizar el repositorio, reiniciar únicamente Grafana y recargar la página (`docker restart monitoring-lab-grafana-1`).
- CPU: proporción de tiempo no inactivo por procesador lógico (puede diferir del Administrador de tareas en CPU híbridas).
- RAM: total y disponible para Windows; porcentaje no disponible.
- Discos: utilización de unidades con letra y tasas de lectura/escritura.
- Red: bytes por segundo por interfaz (también incluye interfaces virtuales).
- Procesos/threads y tiempo desde arranque.
- Alertas orientativas: exportador inaccesible 1 minuto; CPU, RAM o disco por encima del 90 % durante 5 minutos. No envían notificaciones externas.

## Parar sin dejar alertas por una parada voluntaria

Eliminar solo el archivo local de descubrimiento (está ignorado por Git):

```powershell
Remove-Item -LiteralPath prometheus/windows-targets/windows.local.json
```

Esperar a que desaparezca el objetivo de Targets y pulsar Ctrl+C en la consola del exporter. Para parar todo el laboratorio: `docker compose down` y salir de Docker Desktop. No usar `--volumes` si se desea conservar el historial. No se toca ningún servicio del sistema.

## Validación

El workflow Windows exporter metrics contract prueba en un runner Windows desechable la versión fijada, el endpoint de salud y que todas las métricas usadas en el dashboard se emiten. El workflow Linux del laboratorio valida la configuración Prometheus y el aprovisionamiento de ambos dashboards. Esto no sustituye la comprobación de valores y alertas en el ordenador real.

## Caso real: incidencia de almacenamiento (21/12/2026)

Validación manual en el equipo Windows del autor con Docker Desktop y exporter portátil. No se generó carga artificial ni se cambió el umbral de alerta.

| Etapa | Evidencia observada |
| --- | --- |
| Detección | `WindowsDiskAlmostFull` pasó de `PENDING` a `FIRING` tras mantenerse el uso del disco C: por encima del 90 % durante 5 minutos. |
| Diagnóstico | Consulta de solo lectura con `Get-Volume`: capacidad 926,29 GiB; espacio disponible 53,95 GiB. La revisión de almacenamiento identificó imágenes de disco y archivos comprimidos que el autor ya no necesitaba. |
| Resolución | El autor confirmó y eliminó de forma selectiva esos archivos; la intervención fue manual, no una remediación automática de Prometheus. |
| Recuperación | `Get-Volume` mostró 209,12 GiB libres (155,17 GiB recuperados). Grafana registró la caída de ocupación hasta aproximadamente 77,42 % y Prometheus volvió a `INACTIVE` en las seis reglas del laboratorio. El exporter siguió conectado. |

Las cifras de PowerShell se expresan en GiB (`1GB` equivale a 2^30 bytes en PowerShell). El valor de alerta previo fue 94,18 % aproximadamente. No se midió el tiempo exacto de recuperación.

### Evidencias visuales

Capturas reales revisadas y autorizadas por el autor para esta PR. No incluyen nombres de archivos, rutas personales ni credenciales; los nombres de host mostrados corresponden a alias genéricos del laboratorio.

**Detección (PENDING):**

![Regla de disco en PENDING](evidence/windows-disk-pending.png)

**Incidente activo (FIRING):**

![Regla de disco en FIRING](evidence/windows-disk-firing.webp)

**Recuperación observada en Grafana:**

![Descenso del porcentaje de uso de disco con exporter conectado](evidence/windows-disk-recovery.webp)

**Todas las alertas inactivas:**

![Reglas HTTP y Windows inactivas](evidence/windows-alerts-inactive.webp)

La validación acredita el ciclo de detección y recuperación local, no envío de notificaciones, SLA de producción ni remediación automática. Los paneles inferiores de actividad de disco, red y procesos no se verificaron visualmente durante este caso. No se publican datos de telemetría ni identificadores locales sin revisión.

