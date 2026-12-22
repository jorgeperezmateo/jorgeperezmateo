# Windows IT Automation Toolkit

Herramientas de diagnóstico y documentación para soporte IT L1/L2 y administración de Windows.

**Autor:** Jorge Pérez Mateo · [Portfolio](https://jorgeperezmateo.github.io/jorgeperezmateo/)

## Objetivo

Automatizar comprobaciones habituales de un técnico de sistemas sin alterar el equipo: sistema operativo, almacenamiento, servicios de seguridad y eventos recientes.

## Componentes

- [Get-SystemHealth.ps1](scripts/Get-SystemHealth.ps1): recopila información básica del sistema, unidades locales, Defender y eventos recientes.
- [Guía de ejecución](docs/usage.md): requisitos, ejecución y privacidad.
- [Plan de validación](docs/validation.md): pruebas previstas y estado.

## Ejecución

En Windows PowerShell 5.1 o PowerShell 7 (en Windows), desde la carpeta `scripts`:

```powershell
.\Get-SystemHealth.ps1
```

Para guardar un informe local:

```powershell
.\Get-SystemHealth.ps1 -ReportPath "$env:USERPROFILE\Desktop\system-health.txt"
```

El informe puede contener información sensible del equipo. No lo publiques sin revisarlo y anonimizarlo.

## Alcance y seguridad

- No elimina archivos, no cambia servicios ni políticas, no instala programas y no reinicia Windows.
- No solicita credenciales ni transmite información a servicios externos.
- El informe se guarda **solo si se especifica** `-ReportPath`.
- Algunas consultas pueden estar limitadas por permisos, versión de Windows o disponibilidad de Defender.
- Ejecutar solo en equipos propios o autorizados.
- Los resultados requieren interpretación humana; no sustituyen un diagnóstico completo.

## Demostración guiada

- [Informe sintético comentado](docs/demo-report.md): ejemplo de salida y criterios de interpretación. **No es una ejecución real.**

## Estado

**v0.1 — Publicado; ejecución inicial observada en Windows 11 Pro (21/12/2026).** Las pruebas iniciales de sintaxis y salvaguardas estáticas se ejecutan en CI. La exportación, la protección de sobrescritura y otros escenarios funcionales siguen pendientes. Consulta el [plan y evidencias](docs/validation.md).

## Próximas mejoras

Pruebas reproducibles, filtros de eventos configurables, salida JSON opcional y comprobaciones de integridad no destructivas.
