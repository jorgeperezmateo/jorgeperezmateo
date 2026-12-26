# Laboratorio de monitorización HTTP con Docker Compose

[English version](README.en.md)

## Ficha técnica para administración de sistemas

**Objetivo.** Detectar interrupciones de un servicio HTTP y diagnosticar presión de almacenamiento en un equipo personal.

**Arquitectura e implementación.** Docker Compose, NGINX de prueba, Blackbox Exporter, Prometheus y Grafana; Windows Exporter opcional para métricas del host.

**Diagnóstico.** Caída HTTP simulada con recuperación comprobada. En Windows, una alerta de ocupación superior al 90 % permitió investigar el disco y recuperar manualmente 155,17 GiB.

**Validación.** Diez comprobaciones en CI, estado PENDING y recuperación local; FIRING observado en CI. Ocupación del disco de 94,18 % a 77,42 %. [Evidencia HTTP](evidence/README.md) · [Caso Windows](WINDOWS.md).

**Seguridad, reproducción y límites.** Puertos locales ligados a loopback, red interna y métricas Windows optativas. Se incluye procedimiento Compose; no se midió tiempo exacto de recuperación ni se acredita producción.


**Objetivo:** desplegar observabilidad de un servicio web, detectar una caída de forma automática y verificar su recuperación. Proyecto reproducible de sistemas/DevOps; no requiere servicios cloud de pago.

**Validación:** prueba de integración en GitHub Actions superada (10 comprobaciones registradas) y despliegue local en Windows 11 con Docker Desktop/WSL2 el 21 de diciembre de 2026. Consultar [evidencias de ejecución e incidente](evidence/README.md) y el [workflow Monitoring lab integration](https://github.com/jorgeperezmateo/jorgeperezmateo/actions/workflows/monitoring-lab.yml).

## Arquitectura

```mermaid
flowchart LR
  U[Operador local] --> G[Grafana :13000]
  U --> P[Prometheus :19090]
  G --> P
  P --> B[Blackbox Exporter :9115]
  B --> N[NGINX demo :80]
  P --> R[Reglas de alerta]
```

Grafana consulta las series de Prometheus; Prometheus recoge métricas del servicio mediante una sonda HTTP de Blackbox Exporter. Solo Grafana y Prometheus publican puertos, ligados a 127.0.0.1. NGINX y Blackbox son internos a la red Compose. Los datos se guardan en volúmenes del proyecto; Prometheus conserva hasta siete días o aproximadamente 512 MB de bloques TSDB (no es un límite global de disco).

| Componente | Versión inicial | Función |
| --- | --- | --- |
| Prometheus | 3.17.0 | Métricas, PromQL y alertas |
| Blackbox Exporter | 0.30.0 | Sonda HTTP |
| Grafana OSS | 13.4.0 | Dashboard aprovisionado |
| NGINX | 1.30.9-alpine | Servicio de prueba |

Etiquetas de versión explícitas, no digests inmutables. Revisar actualizaciones y vulnerabilidades antes de reutilizar el laboratorio. Dependencias oficiales: [Prometheus](https://github.com/prometheus/prometheus/releases), [Blackbox](https://github.com/prometheus/blackbox_exporter/releases), [Grafana](https://grafana.com/grafana/download?edition=oss), [NGINX](https://nginx.org/en/download.html).

## Requisitos

- Docker Engine + Compose v2 en Linux o Docker Desktop en Windows con motor WSL2 y contenedores Linux; uso personal bajo las condiciones aplicables.
- Git y Python 3 para la prueba automatizada.
- Puertos locales 13000 y 19090 libres. Se recomienda comenzar con al menos 2 GB de memoria disponible para este laboratorio, sin contar Windows o Docker Desktop.

## Puesta en marcha

Clonar el repositorio y acceder a `projects/monitoring-lab`. En Linux/WSL Bash:

```bash
read -rsp 'Contraseña nueva de Grafana: ' GRAFANA_LAB_PASSWORD
echo
export GRAFANA_LAB_PASSWORD
docker compose config --quiet
docker compose up -d
docker compose ps
```

En PowerShell 7 (en la misma sesión):

```powershell
$env:GRAFANA_LAB_PASSWORD = Read-Host 'Contraseña nueva de Grafana' -MaskInput
docker compose config --quiet
docker compose up -d
docker compose ps
```

Utiliza una contraseña única para este laboratorio. No la guardes en Git ni compartas capturas que la contengan; la contraseña inicial se aplica solo al crear la base de datos de Grafana. Conserva la misma para posteriores arranques si mantienes su volumen. En instalaciones nuevas no se usa una contraseña por defecto.

- Grafana: http://127.0.0.1:13000 — usuario `admin`; abre Dashboards → Labs → Observabilidad · laboratorio HTTP.
- Prometheus: http://127.0.0.1:19090 — Status → Targets y Alerts.
- Espera varias recogidas de métricas (intervalo de cinco segundos).

El laboratorio es local y no es una configuración de producción: Prometheus no tiene autenticación, las conexiones locales son HTTP y el motor Docker permite a sus administradores inspeccionar contenedores. No abrir puertos a Internet.

## Demostración de incidente

1. Confirma que el dashboard muestra servicio operativo, código HTTP 200 y latencia.
2. Ejecuta `docker compose stop demo` para simular una caída únicamente del NGINX de laboratorio.
3. Observa `probe_success = 0` y la alerta `DemoServiceDown` tras 15 s de condición persistente más el tiempo de evaluación.
4. Ejecuta `docker compose start demo`.
5. Confirma que la sonda vuelve a 1 y la alerta deja de estar activa.

| PromQL | Qué demuestra |
| --- | --- |
| `probe_success{job="demo-http"}` | Disponibilidad puntual |
| `probe_http_status_code{job="demo-http"}` | Código HTTP |
| `probe_duration_seconds{job="demo-http"}` | Duración de la sonda |
| `100 * avg_over_time(probe_success{job="demo-http"}[5m])` | Porcentaje de sondas exitosas en cinco minutos (no SLA contractual) |
| `up{job="demo-http"}` | Si se pudo recoger la métrica del exporter, distinto de si el servicio funciona |

La alerta se evalúa en Prometheus. No incluye Alertmanager ni notificaciones externas en esta primera fase.

## Prueba automatizada y parada

Con el laboratorio recién creado y su contraseña inicial en la variable de entorno, desde la raíz de este proyecto:

```bash
python3 tests/smoke.py
```

En Windows se puede usar `py -3 tests/smoke.py`. La prueba verifica aprovisionamiento de Grafana, datasource, código 200, latencia, detección de caída, alerta y recuperación. Detiene y vuelve a arrancar exclusivamente el contenedor demo del proyecto. CI usa un stack efímero y una contraseña aleatoria.

Para parar conservando datos: `docker compose down`. No usar `--volumes` salvo que se quiera borrar explícitamente los datos del laboratorio. El workflow solo borra sus propios volúmenes efímeros.

## Evidencias del equipo personal

[Informe de validación local y seis capturas](evidence/README.md). Se observó el estado PENDING y la recuperación a INACTIVE en el equipo personal; el estado FIRING se comprobó en CI, sin captura local. No se midió un tiempo exacto de recuperación.

## Ampliación opcional: Windows

[Windows Monitoring](WINDOWS.md) permite activar métricas del host mediante Windows Exporter portátil y un dashboard adicional. Está desactivado por defecto; no requiere publicar puertos en la red local.

## Evolución

Añadir Node Exporter en una VM Linux para CPU/RAM/disco (las métricas Linux de Docker Desktop no corresponden necesariamente al host Windows), Alertmanager y reglas de supervisión de recursos. Este laboratorio mide servicios, no acredita monitorización de un entorno productivo.
