# Guía de ejecución

## Requisitos

- Windows 10/11.
- Windows PowerShell 5.1 o PowerShell 7 con cmdlets de Windows disponibles.
- Permisos para consultar información local. Algunas consultas pueden estar restringidas.

## Pasos

1. Descarga el archivo `Get-SystemHealth.ps1` desde el repositorio y revisa su código.
2. Abre PowerShell en la carpeta donde lo hayas guardado.
3. Ejecuta `.\Get-SystemHealth.ps1`.
4. Si necesitas un archivo de texto, utiliza `-ReportPath` con una ruta nueva.
5. Revisa y anonimiza la salida antes de compartirla.

Si una política de ejecución bloquea el archivo, consulta `Get-ExecutionPolicy -List`. No desactives políticas corporativas ni la seguridad global del equipo.

## Qué analiza

| Apartado | Información |
| --- | --- |
| Sistema | Versión, compilación, último arranque, RAM |
| Almacenamiento | Capacidad y espacio libre de discos locales |
| Defender | Estado de antivirus, protección en tiempo real y firmas |
| Eventos | Hasta 10 errores o advertencias recientes del registro System |

## Privacidad

La salida puede revelar versión de Windows, discos, proveedores de eventos y otros datos del equipo. El script no envía datos a Internet. Si eliges guardar un informe, se escribe exclusivamente en la ruta indicada y nunca sobrescribe uno existente.

## Limitaciones

No mide la salud física de los discos (SMART), no analiza malware y no repara incidencias. Un evento de error aislado no demuestra un fallo persistente.
