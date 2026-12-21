# Procedimiento de diagnóstico de conectividad

## 1. Delimitar la incidencia

Registra: síntoma exacto, hora, alcance (un equipo o varios), conexión por cable/Wi-Fi, cambios recientes y si falla Internet, DNS o un servicio específico.

## 2. Revisar configuración IP

**Windows**
```powershell
ipconfig /all
Get-NetIPConfiguration
Get-NetAdapter
```

**Linux**
```bash
ip -br addr
ip route
```

Comprueba dirección IP, máscara/prefijo, puerta de enlace, DNS y estado del enlace. Una dirección 169.254.x.x en Windows puede indicar ausencia de concesión DHCP, aunque no es una prueba concluyente.

## 3. Probar conectividad por capas

1. **Interfaz:** confirma que el adaptador está activo y tiene enlace.
2. **Puerta de enlace:** identifica la puerta de enlace real y prueba `ping` (puede bloquear ICMP).
3. **Salida IP:** prueba una dirección externa autorizada, por ejemplo `1.1.1.1` si la política de red lo permite.
4. **DNS:** resuelve `example.com` con `Resolve-DnsName example.com` en Windows o `getent hosts example.com` en Linux.
5. **Servicio:** prueba el puerto concreto, por ejemplo `Test-NetConnection example.com -Port 443` en Windows.

**Importante:** un ping fallido no demuestra por sí solo que un destino esté caído: ICMP puede estar filtrado.

## 4. Interpretación rápida

| Observación | Hipótesis inicial | Próxima comprobación |
| --- | --- | --- |
| Sin IP válida | DHCP, VLAN o enlace | Estado del adaptador, DHCP y puerto |
| Puerta de enlace inaccesible | Red local, ruta o filtrado ICMP | Tabla de rutas y acceso al servicio |
| IP externa funciona, nombre no resuelve | DNS | Servidores configurados y consultas |
| DNS funciona, servicio falla | Puerto, firewall, proxy o aplicación | Probar puerto y registros |
| Varios equipos fallan a la vez | Infraestructura compartida | Switch, uplink, DHCP, DNS y cambios |

## 5. Escalado y cierre

Documenta síntomas, alcance, pruebas realizadas, resultados (anonimizados), hipótesis descartadas y evidencia de recuperación. No modifiques configuración de producción sin autorización y plan de reversión.
