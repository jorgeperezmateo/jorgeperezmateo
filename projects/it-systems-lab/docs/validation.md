# Validación y evidencias del laboratorio

## Estado de validación

- [x] Archivos publicados en GitHub y recuperados correctamente mediante la API.
- [x] Revisado el código para evitar cambios de configuración, escritura de archivos y solicitud de credenciales.
- [x] Corregido el formato de los saltos de línea de PowerShell.
- [x] Primera ejecución real en Windows PowerShell 5.1 (21/12/2026); ver resumen anonimizado abajo.
- [x] Nueva ejecución de la versión mejorada en Windows PowerShell 5.1 (21/12/2026, 20:01:17), verificada visualmente mediante captura del autor.
- [x] Primera comprobación visual de DNS, ICMP y TCP en equipo propio, a partir de captura aportada por el autor.
- [ ] Registro de versión de PowerShell y resultado anonimizado.

**Ambas versiones se ejecutaron en Windows PowerShell 5.1 el 21/12/2026.** La segunda ejecución validó visualmente la corrección de formato. Queda registrar la versión exacta mediante `$PSVersionTable.PSVersion`. El ejemplo de más abajo sigue siendo sintético, no una captura real.

## Cómo validar en Windows

1. Descarga el script desde GitHub y revisa su contenido.
2. Abre PowerShell en la carpeta donde lo has guardado.
3. Comprueba la versión con `$PSVersionTable.PSVersion`.
4. Ejecuta `.\Test-NetworkHealth.ps1`. Si la política de ejecución impide hacerlo, consulta la política del equipo antes de cambiar nada.
5. Comprueba que aparecen las cinco secciones: adaptadores, configuración IP, DNS, ICMP y TCP.
6. Verifica que la salida no incluye datos sensibles antes de compartirla.

## Ejemplo de resultado ficticio (no real)

```text
=== IT Systems Lab | Network Health ===
Fecha: 2026-12-21 19:00:00
No se realizan cambios en el sistema.

--- Adaptadores activos ---
Name       LinkSpeed Status
Ethernet   1 Gbps    Up

--- Configuración IP ---
InterfaceAlias : Ethernet
IPv4Address    : 192.0.2.10
IPv4DefaultGateway : 192.0.2.1

--- Resolución DNS ---
Name         Type IPAddress
example.com  A    192.0.2.20

--- Prueba ICMP ---
Respuesta ICMP de 1.1.1.1: True

--- Prueba TCP ---
TCP example.com:443 accesible: True
```

Las direcciones `192.0.2.0/24` se usan como valores reservados para documentación. Los resultados y tiempos anteriores son inventados.

## Lista de revisión técnica

- ¿El adaptador esperado está activo?
- ¿La IP y puerta de enlace corresponden a la red?
- ¿DNS resuelve el nombre esperado?
- ¿Se interpreta correctamente que ICMP puede estar filtrado?
- ¿La prueba TCP comprueba el puerto del servicio?
- ¿Se registran los errores sin detener todas las comprobaciones?
- ¿Se han anonimizado nombres de equipo, direcciones internas y dominios privados?

## Próximo paso

Registrar la versión exacta de PowerShell y ampliar las pruebas de regresión en un equipo propio o autorizado, sin publicar identificadores ni información de redes de terceros.

## Evidencia real anonimizada — 21/12/2026

El autor compartió una captura de la ejecución de la primera versión del script en Windows PowerShell 5.1. Se observaron los siguientes resultados:

| Comprobación | Resultado observado |
| --- | --- |
| Adaptador Ethernet | Activo, enlace negociado a 1 Gbps |
| Consulta DNS a example.com | Registros A y AAAA devueltos |
| ICMP a 1.1.1.1 | True |
| TCP a example.com:443 | True |
| Finalización | Mensaje de diagnóstico finalizado, sin error visible |

**Limitaciones:** el formato de IPv4/gateway/DNS de la primera versión era poco legible y la consola mostró caracteres españoles mal codificados. La corrección se validó visualmente en la segunda ejecución descrita más abajo. No se publican IP locales, DNS del usuario, nombres de equipo ni la captura original. Una negociación de 1 Gbps no equivale a una medición de velocidad de Internet.

## Segunda ejecución real anonimizada — 21/12/2026, 20:01:17

El autor ejecutó la versión corregida del script en Windows PowerShell 5.1 y compartió una captura. Se comprobó visualmente:

| Comprobación | Resultado observado |
| --- | --- |
| Ethernet | Activo, enlace negociado a 1 Gbps |
| Configuración IPv4 y gateway | Mostrada como valores legibles, sin objetos PowerShell |
| DNS | Se muestran servidores configurados y example.com devuelve registros A y AAAA |
| ICMP a 1.1.1.1 | True |
| TCP a example.com:443 | True |
| Fin de ejecución | Mensaje de finalización, sin errores visibles |

**Notas:** los encabezados de consola se muestran correctamente. La salida aún incluye DNS duplicados, que se podrán deduplicar en una iteración posterior. No se publica la captura ni las direcciones privadas, el nombre de usuario o los servidores DNS concretos. Los resultados son pruebas de conectividad, no una auditoría de seguridad ni una medición de ancho de banda.
