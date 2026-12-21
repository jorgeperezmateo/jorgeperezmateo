# Casos prácticos simulados

Estos ejercicios son **escenarios ficticios de laboratorio**, no intervenciones profesionales verificadas.

## Caso 1: equipo sin conectividad

**Síntoma:** el equipo no accede a recursos de red.

**Hipótesis:** enlace físico, adaptador deshabilitado, DHCP o configuración IP.

**Procedimiento:** comprobar enlace; revisar `ipconfig /all`; identificar puerta de enlace; contrastar con un equipo de referencia autorizado.

**Criterio de resolución:** IP y ruta válidas y acceso al recurso esperado. No asumir que una respuesta ICMP es imprescindible.

## Caso 2: acceso por IP, fallo por nombre

**Síntoma:** el servicio responde por IP pero falla por hostname.

**Hipótesis:** resolución DNS incorrecta, caché o registro inexistente.

**Procedimiento:** consultar `Resolve-DnsName`, comprobar servidores DNS configurados y comparar la respuesta con el registro esperado.

**Criterio de resolución:** el nombre resuelve a la dirección correcta y el servicio vuelve a responder.

## Caso 3: página web no accesible

**Síntoma:** la resolución DNS funciona pero HTTPS falla.

**Hipótesis:** proxy, firewall, puerto bloqueado, certificado o servicio remoto.

**Procedimiento:** `Test-NetConnection example.com -Port 443`; revisar configuración de proxy y mensajes del navegador; contrastar desde otra red autorizada.

**Criterio de resolución:** conexión TLS y carga del servicio, no solo respuesta a ping.

## Caso 4: incidencia intermitente

**Síntoma:** pérdidas puntuales de acceso a la red.

**Hipótesis:** enlace inestable, saturación, Wi-Fi, driver o infraestructura.

**Procedimiento:** registrar tiempos y alcance, consultar eventos y contadores de interfaz, contrastar con otros equipos.

**Criterio de resolución:** ausencia de nuevas interrupciones durante un periodo de observación definido.
