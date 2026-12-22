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
