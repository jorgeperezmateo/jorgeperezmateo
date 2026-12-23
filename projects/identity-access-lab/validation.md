# Validación — primera fase (22/12/2026)

Resultado observado en Node.js 24: **6 pruebas correctas, 0 fallos**. La comprobación offline se realiza con `node --test projects/identity-access-lab/model.test.cjs`. Esta prueba no instala servicios ni inicia sesión en ninguna cuenta. Verifica una fixture ficticia y un modelo limitado de acceso.

| Comprobación | Alcance |
| --- | --- |
| Estructura | 3 OUs hijas, 2 grupos, 3 cuentas ficticias deshabilitadas, 2 membresías |
| Repetibilidad | Plan determinista sin mutación del fixture |
| Separación | Lectura hipotética limitada al ámbito asignado |
| Operaciones rechazadas | Escritura, borrado, lectura de datos, asignación de roles |
| Rechazo de entradas | Ámbitos amplios y roles privilegiados |
| Invariantes | Dominio de prueba fijo, usuarios deshabilitados, nombres y grupos válidos |

## Validación integrada — 23/12/2026

El [laboratorio empresarial Windows](../windows-enterprise-lab/validation.md) documenta la promoción AD DS, DNS A/SRV, creación del fixture, GPO efectiva, acceso SMB de las tres identidades y deshabilitación final. Se resolvió la localización del grupo predeterminado mediante su RID 513. El resultado comunicado de la última inspección fue correcto; no se conserva un informe completo de dcdiag ni una prueba real de colisiones. Las seis pruebas de la primera fase siguen siendo offline. Bicep y la autorización efectiva en Azure permanecen pendientes, sin despliegue cloud.
