# Validación y evidencias del laboratorio

## Estado de validación

- [x] Archivos publicados en GitHub y recuperados correctamente mediante la API.
- [x] Revisado el código para evitar cambios de configuración, escritura de archivos y solicitud de credenciales.
- [x] Corregido el formato de los saltos de línea de PowerShell.
- [ ] Ejecución real en Windows 11.
- [ ] Comprobación del resultado de cada prueba en una red autorizada.
- [ ] Registro de versión de PowerShell y resultado anonimizado.

**No se ha ejecutado el script en Windows.** El ejemplo siguiente es sintético y no constituye una evidencia de ejecución.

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

Ejecutar el script en un equipo propio o autorizado y documentar el resultado real, sin publicar identificadores ni información de redes de terceros.
