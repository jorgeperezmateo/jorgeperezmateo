# Validación local — 21/12/2026

**Entorno:** Windows 11, Docker Desktop con WSL2, Docker 29.10.2 y Compose 5.8.1. Se descargaron las cuatro imágenes versionadas y `docker compose ps` confirmó los cuatro contenedores en estado Up.

## Estado inicial

![Tres objetivos UP en Prometheus](01-prometheus-targets.webp)

Prometheus recopila métricas de los tres objetivos: blackbox, demo-http y prometheus. El estado UP indica que se pudo recoger la métrica del exporter; no garantiza por sí solo el éxito de la sonda HTTP.

![Grafana operativo](02-grafana-healthy.webp)

La sonda obtuvo HTTP 200, disponibilidad observada del 100 % y duración aproximada de 1–1,8 ms durante las muestras iniciales. Datos del intervalo mostrado, no un SLA.

## Incidente controlado

Se ejecutó `docker compose stop demo` para detener únicamente NGINX.

![Alerta pendiente](03-alert-pending.webp)

La alerta DemoServiceDown pasó a PENDING. La otra regla, MonitoringProbeFailed, seguía inactiva.

![Grafana durante el incidente](04-grafana-outage.webp)

Grafana mostró CAÍDO, código de sonda 0 (sin respuesta HTTP), duración de aproximadamente 3 segundos (timeout) y un descenso del porcentaje observado hasta aproximadamente el 82 %. La monitorización quedó recogiendo métricas durante el incidente.

## Recuperación

Se ejecutó `docker compose start demo`.

![Grafana tras volver a arrancar el servicio](05-grafana-recovery.webp)

El indicador instantáneo volvió a OPERATIVO; los gráficos históricos aún registraban la caída. No se deduce un tiempo exacto de recuperación de las capturas.

![Reglas inactivas después de la recuperación](06-alert-inactive.webp)

Prometheus mostró ambas reglas INACTIVE. La captura del estado FIRING local no se obtuvo, por lo que no se afirma haberlo observado localmente.

## Validación automatizada independiente

El job de integración de la PR #18 registró 10 comprobaciones satisfactorias: salud de Grafana, aprovisionamiento de dashboard y datasource, disponibilidad, HTTP 200, latencia, detección de caída, alerta FIRING, recuperación y desactivación de alerta. Consulte los [checks de la PR #18](https://github.com/jorgeperezmateo/jorgeperezmateo/pull/18/checks) y los logs del workflow Monitoring lab integration.

**Alcance:** laboratorio de servicios HTTP, no entorno de producción ni monitorización del hardware Windows. No se publican credenciales ni datos de terceros.
