# Copias de seguridad y recuperación verificada

Práctica local de backup, verificación de integridad SHA-256 y restauración en un destino nuevo, con Python 3.12+ sin dependencias externas.

```mermaid
flowchart LR
  S[Datos de prueba] --> B[Directorio backup + manifiesto]
  B --> V[Verificación SHA-256]
  V --> R[Restauración separada]
  R --> C[Comparación con manifiesto]
```

Desde la carpeta del proyecto, utilizando carpetas de ejemplo propias:

```bash
mkdir source-demo
printf 'dato ficticio\n' > source-demo/example.txt
python3 backup.py backup source-demo backup-demo
python3 backup.py verify backup-demo
python3 backup.py restore backup-demo restored-demo
```

El origen no se altera. El destino debe ser inexistente, separado del origen; no se sobrescribe ni se elimina ningún directorio existente. Rechaza enlaces simbólicos, archivos especiales, rutas peligrosas, colisiones de nombres y datos de más de 100 MiB. Se verifican bytes de archivos regulares; no se preservan directorios vacíos, ACL, propietario, timestamps ni metadatos especiales. Los permisos POSIX restrictivos son orientativos en Windows. Si una copia falla, puede quedar un directorio incompleto creado durante esa operación: revisarlo antes de eliminarlo manualmente.

## Alcance profesional

Los tests usan archivos sintéticos y comprueban copia/restauración byte a byte, corrupción detectada, rechazo de sobrescritura, rutas manipuladas y enlaces. El manifiesto comprueba integridad accidental, **no autenticidad** frente a un atacante capaz de alterar datos y manifiesto. No utilizar con fuentes que cambian durante la copia ni directorios compartidos con escritores hostiles. No incluye cifrado, almacenamiento remoto/inmutable, retención, RPO/RTO medidos ni política 3-2-1; serían una segunda fase. No utilizar como único backup de información importante.


## Validación local (22/12/2026)

Prueba manual en Windows, PowerShell y Python 3.12.10, con dos archivos de texto ficticios en un directorio temporal exclusivo. Los resultados se transcriben de las capturas y la confirmación del autor; no se publican rutas personales ni los archivos de prueba.

| Comprobación | Resultado |
| --- | --- |
| Backup | PASS: backup: 2 files verified. |
| Verificación inicial | PASS: verify: 2 files verified. |
| Restauración | PASS: restore: 2 files verified. |
| Comparación independiente | Get-FileHash (SHA-256) confirmó hashes iguales en ambos archivos originales y restaurados (True, True). |
| Corrupción controlada | Una copia separada del backup fue alterada. Verify devolvió ValueError: backup verification failed y código de salida 1. |
| Restauración de copia alterada | El autor confirmó Test-Path False para el destino de restauración fallida; no se creó dicho directorio. |
| Original intacto | La verificación del backup original posterior a la alteración de la copia devolvió PASS: verify: 2 files verified y código de salida 0. |

No se probaron datos personales, pérdidas de soporte físico, ataques contra el manifiesto, cifrado, restauración de ACL ni RPO/RTO. La comparación de hashes verifica el contenido en bytes de los dos archivos, no la preservación de metadatos. Las pruebas automáticas de rechazo de sobrescritura, rutas manipuladas y enlaces siguen siendo independientes de esta comprobación manual.
