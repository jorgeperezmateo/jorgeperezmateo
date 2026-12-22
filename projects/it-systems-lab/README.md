# IT Systems & Network Troubleshooting Lab

Laboratorio práctico de diagnóstico de sistemas Windows y Linux, orientado a soporte IT L1/L2 y administración de sistemas junior.

**Autor:** Jorge Pérez Mateo · [Portfolio](https://jorgeperezmateo.github.io/jorgeperezmateo/)

## Objetivo

Documentar un flujo de diagnóstico reproducible para incidencias habituales: pérdida de conectividad, problemas DNS, fallos de acceso a servicios y comprobaciones básicas de rendimiento del equipo.

> Proyecto de laboratorio. No se presentan estas pruebas como incidencias reales de clientes ni se incluyen datos de empresas o centros educativos.

## Contenido

| Recurso | Descripción |
| --- | --- |
| [Guía de diagnóstico de red](docs/network-troubleshooting.md) | Procedimiento paso a paso para Windows y Linux |
| [Casos prácticos](docs/cases.md) | Escenarios simulados, hipótesis y criterios de resolución |
| [Validación y evidencias](docs/validation.md) | Checklist de pruebas y salida sintética identificada como ejemplo |
| [Script PowerShell](scripts/Test-NetworkHealth.ps1) | Diagnóstico de red no destructivo en Windows |

## Requisitos

- Windows 10/11 con PowerShell 5.1+ para el script.
- Para los comandos Linux: una distribución con `ip`, `ping` y `getent` (según disponibilidad).
- No requiere credenciales, herramientas de pago ni acceso a redes corporativas.

## Ejecución en Windows

Desde PowerShell, situado en `scripts`:

```powershell
.\Test-NetworkHealth.ps1
```

Si tu política de ejecución bloquea el script, revísalo antes de ejecutarlo. No es necesario desactivar globalmente las protecciones del sistema.

Opcionalmente, cambia los destinos:

```powershell
.\Test-NetworkHealth.ps1 -DnsName example.com -TestAddress 1.1.1.1
```

## Seguridad y alcance

- Solo lectura y pruebas de conectividad; no modifica DNS, adaptadores, firewall ni rutas.
- No requiere privilegios elevados.
- No recopila contraseñas ni envía registros a servidores propios.
- Las direcciones IP y resultados de diagnóstico pueden ser sensibles: revisa y anonimiza cualquier salida antes de compartirla.
- Ejecuta pruebas únicamente en equipos y redes donde tengas autorización.

## Demostración guiada

- [Escenario hipotético de fallo DNS](docs/demo-scenario.md): topología, comandos, hipótesis y evidencias previstas. **No es una incidencia real.**

## Próximas mejoras

- Ampliar las pruebas estáticas de CI con pruebas funcionales de diagnóstico.
- Añadir casos de DHCP, impresoras, recursos compartidos y servicios.
- Crear un entorno de laboratorio aislado con máquinas virtuales.

## Estado

**Versión inicial:** documentación y script disponibles; dos ejecuciones observadas en Windows PowerShell 5.1 el 21/12/2026, incluida la versión corregida. Los casos guiados son simulados; no se garantiza compatibilidad con todas las redes. Consulta las [evidencias y limitaciones](docs/validation.md).
