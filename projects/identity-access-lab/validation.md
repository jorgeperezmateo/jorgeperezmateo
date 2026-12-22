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

La verificación funcional pendiente incluye arranque de AD DS, diagnóstico DNS, aplicación idempotente del script, prueba de colisión, GPO efectiva en cliente, compilación Bicep y verificación de permisos efectivos en Azure autorizado. No existen aún evidencias de estas ejecuciones.
