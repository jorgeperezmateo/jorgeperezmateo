# Caso demostrativo: equipo con DNS incorrecto

> **Laboratorio hipotético.** No representa una incidencia real ni una ejecución validada.

## Topología de referencia

```text
[PC Windows] -- Ethernet -- [Switch] -- [Router] -- Internet
  IP: 192.0.2.10/24                  DNS esperado: 192.0.2.1
  DNS configurado: 192.0.2.53 (ejemplo erróneo)
```

Las direcciones `192.0.2.0/24` son reservadas para documentación. No deben utilizarse como configuración de una red real.

## Síntoma

El usuario puede acceder a recursos por IP, pero falla la resolución de nombres. Hipótesis inicial: problema de DNS, sin descartar problemas de conectividad.

## Procedimiento de diagnóstico

| Paso | Comando Windows | Qué se busca |
| --- | --- | --- |
| 1 | `ipconfig /all` | IP, máscara, puerta de enlace y servidores DNS |
| 2 | `ping <IP_de_puerta_de_enlace>` | Respuesta de la puerta de enlace (si permite ICMP) |
| 3 | `Resolve-DnsName example.com` | Resolución del nombre mediante DNS |
| 4 | `Test-NetConnection example.com -Port 443` | Conectividad TCP hacia un servicio, si resuelve |
| 5 | `Get-DnsClientServerAddress` | Configuración DNS efectiva por interfaz |

## Resultados hipotéticos

- Enlace Ethernet activo y puerta de enlace accesible.
- El acceso a un destino por IP funciona.
- `Resolve-DnsName` falla o agota el tiempo.
- La configuración DNS no coincide con la prevista para el laboratorio.

**Conclusión provisional:** la configuración DNS es una causa plausible; confirmar contra el servidor DNS esperado antes de modificar nada.

## Validación de una corrección autorizada

Un administrador aplica la configuración aprobada. Después se repiten la resolución DNS y el acceso al servicio; se documenta el antes y el después. **Esta guía no realiza cambios en equipos reales.**

## Evidencias seguras para el portfolio

Capturas de una máquina virtual aislada, comandos ejecutados, resultados anonimizados, hipótesis descartadas y una conclusión trazable. No publicar nombres de equipos, IP internas de terceros, credenciales ni datos de usuarios.

**Estado:** caso documental; pendiente de ejecutar en un laboratorio aislado.
