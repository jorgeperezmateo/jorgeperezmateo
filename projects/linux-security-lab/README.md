# Linux: auditoría de seguridad no destructiva

Lectura limitada sobre una raíz explícita: comprueba bits de permisos de passwd y shadow (solo metadatos) y dos directivas de sshd_config. No abre shadow, cambia permisos, reinicia SSH, modifica firewall ni transmite información. Resultado PASS (solo la comprobación específica), WARN o UNKNOWN. La presencia de Include o Match produce UNKNOWN: no se deduce la configuración efectiva de SSH del archivo principal.

## Ejecutar

Python 3.12+ sin dependencias externas. En una VM Linux propia y autorizada:

```bash
python3 audit.py --root /
```

En CI se prueban raíces sintéticas, con permisos y configuraciones inventados. No publicar los resultados de sistemas de terceros. Los tests no necesitan root, no instalan herramientas ni cambian el host.

## Interpretación y siguiente paso

- WARN: revisar el contexto, no aplicar cambios automáticamente.
- UNKNOWN: faltan datos o la configuración es más compleja (por ejemplo, usar `sshd -T` en la VM autorizada para comprobar configuración efectiva).
- PASS: únicamente los bits o directivas comprobados, no certificación CIS ni bastionado completo.

Para probar hardening real, crear snapshot de una VM aislada, comprobar un acceso alternativo antes de modificar SSH y documentar cambios y rollback. No se han realizado cambios de seguridad en un entorno real.
