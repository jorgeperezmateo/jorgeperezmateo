# 👋 Hola, soy Jorge Pérez Mateo

### Técnico de Sistemas · Soporte IT · Redes · Automatización

📍 Valencia, España · [LinkedIn](https://www.linkedin.com/in/jorge-perez-mateo-90a333305/) · [Contacto](mailto:jorgeperezmateo1@gmail.com)

Soy técnico informático con experiencia en **soporte L1/L2, mantenimiento de sistemas Windows y Linux, redes e infraestructura IT**. Me interesa resolver problemas reales, documentar soluciones y desarrollar herramientas que faciliten el trabajo diario.

Actualmente trabajo como **Técnico informático en INELCOM**, en entornos educativos, con diagnóstico de incidencias, despliegue y aprovisionamiento de equipos, Microsoft Intune, redes y documentación técnica. Anteriormente he trabajado en **Sercopi Levante**, realizando mantenimiento de equipos, redes, impresoras y soporte remoto y presencial, y en **Versión Digital**, con desarrollo y mantenimiento web, WordPress y Microsoft 365.

## 🛠️ Áreas técnicas

- **Sistemas y soporte:** Windows, Linux, diagnóstico de incidencias, instalación y mantenimiento de equipos.
- **Redes:** configuración y resolución de problemas de conectividad, switching y fundamentos de routing.
- **Entorno profesional:** Microsoft 365, soporte remoto, documentación técnica y atención a usuarios.
- **Desarrollo y automatización:** proyectos personales, scripting y herramientas para optimizar tareas.

## 🎓 Formación y certificaciones

- **ASIR** — Administración de Sistemas Informáticos en Red.
- **DAM** — Desarrollo de Aplicaciones Multiplataforma.
- **Diploma universitario en Análisis y Diseño del Software** — UCAM.
- **Cisco Networking Academy:** CCNAv7 (Introducción a Redes; Switching, Routing and Wireless Essentials; Redes empresariales, Seguridad y Automatización).
- **NDG Linux Essentials**.
- **Claude Academy: Claude Code in Action**.

## Resultados destacados

- **Incidencia de almacenamiento en Windows (equipo propio):** alerta al superar el 90 %, diagnóstico y recuperación manual de 155,17 GiB. [Caso y capturas](projects/monitoring-lab/WINDOWS.md#caso-real-incidencia-de-almacenamiento-21122026).
- **Configuración Linux (laboratorio local):** dos nodos con HTTP 200, detección de deriva sin escritura y convergencia final `changed=0`. [Resultados](projects/ansible-lab/README.md#estado-de-validación).
- **Kubernetes (laboratorio local y automatizado):** escalado 2→3 pods, reposición, rollout y rollback verificados en kind mediante [ejecución CI del 22/12/2026](https://github.com/jorgeperezmateo/jorgeperezmateo/actions/runs/50999876867) y en [la prueba local del equipo personal](projects/kubernetes-lab/README.md#validación-local-22122026), con tres réplicas operativas al terminar.

## 🚀 Proyectos técnicos publicados

[Índice de proyectos en inglés](README.en.md)

[Ver portfolio web](https://jorgeperezmateo.github.io/jorgeperezmateo/) · [English version](https://jorgeperezmateo.github.io/jorgeperezmateo/en.html) · Doce proyectos con documentación, código o procedimientos y evidencias de validación.

### Cuatro proyectos destacados para administración de sistemas

| Proyecto | Resultado observado / alcance | Evidencias y validación |
| --- | --- | --- |
| [Infraestructura empresarial Windows](projects/windows-enterprise-lab/) | Tres VMs Hyper-V aisladas; AD DS/DNS, GPO de 300 s, tres identidades con permisos efectivos, caída y recuperación de SMB y dos archivos restaurados con hashes coincidentes. Validación real 23/12/2026. | [Validación y límites](projects/windows-enterprise-lab/validation.md) · [EN](projects/windows-enterprise-lab/README.en.md) |
| [JPM IT Lab: Intune y Entra ID](projects/intune-endpoint-management/) | Piloto Windows 11 en Hyper-V, inscripción MDM manual, cumplimiento, bloqueo de 300 s, PowerToys y recuperación de comunicación tras error 0x80072ee7 | [Caso técnico ES](projects/intune-endpoint-management/README.md) · [EN](projects/intune-endpoint-management/README.en.md) |
| [Linux y Ansible](projects/ansible-lab/) | Dos nodos Linux, HTTP 200, segunda ejecución sin cambios, detección de deriva sin escritura y restauración bajo demanda | [Resultados](projects/ansible-lab/README.md#estado-de-validación) · [CI](https://github.com/jorgeperezmateo/jorgeperezmateo/actions/workflows/ansible-lab.yml) · [EN](projects/ansible-lab/README.en.md) |
| [Observabilidad HTTP y Windows](projects/monitoring-lab/) | Detección y recuperación de caída HTTP; alerta de almacenamiento real de 94,18 % a 77,42 % de ocupación tras intervención manual | [HTTP](projects/monitoring-lab/evidence/README.md) · [Windows](projects/monitoring-lab/WINDOWS.md) · [CI](https://github.com/jorgeperezmateo/jorgeperezmateo/actions/workflows/monitoring-lab.yml) · [EN](projects/monitoring-lab/README.en.md) |

### Otros proyectos técnicos

| Proyecto | Resultado observado / alcance | Evidencias y validación |
| --- | --- | --- |
| [Azure SysAdmin con Terraform](projects/azure-sysadmin-lab/) | Laboratorio Azure desplegado según registro del operador: Ubuntu, NSG, SSH, incidencias de proveedor/CLI y UFW. Storage fuera del estado; reconciliación pendiente. | [Caso técnico ES](projects/azure-sysadmin-lab/README.md) · [EN](projects/azure-sysadmin-lab/README.en.md) |
| [Terraform e IaC local](projects/terraform-lab/) | Plan, reparación y escalado de dos a tres nodos; Terraform gestiona archivos, Docker Compose los contenedores | [Resultados](projects/terraform-lab/README.md#resultados-de-validación-21122026) · [CI](https://github.com/jorgeperezmateo/jorgeperezmateo/actions/workflows/terraform-lab.yml) |
| [Windows IT Automation Toolkit](projects/windows-it-automation/) | Diagnóstico de solo lectura; cuatro secciones observadas en Windows 11 Pro. Exportación y sobrescritura pendientes de pruebas funcionales | [Validación](projects/windows-it-automation/docs/validation.md) |
| [Sistemas y redes](projects/it-systems-lab/) | Cuatro escenarios simulados; DNS, ICMP y TCP observados en un equipo propio | [Validación](projects/it-systems-lab/docs/validation.md) |
| [Identidades: Active Directory y Azure RBAC](projects/identity-access-lab/) | Modelo offline de Azure RBAC y plantilla Bicep sin despliegue; AD DS, usuarios, grupos y GPO probados en el laboratorio Windows integrado | [Validación y fases pendientes](projects/identity-access-lab/validation.md) |
| [Kubernetes: despliegue y recuperación](projects/kubernetes-lab/) | Manifiestos restringidos, escalado 2→3, reposición, rollout y rollback verificados en un clúster kind temporal en CI y en el equipo personal, con 3/3 réplicas finales. | [Validación local](projects/kubernetes-lab/README.md#validación-local-22122026) · [CI](https://github.com/jorgeperezmateo/jorgeperezmateo/actions/workflows/web-quality.yml) |
| [Auditoría de seguridad Linux](projects/linux-security-lab/) | Auditoría de solo lectura de permisos y configuración SSH; informa límites y ambigüedades. Pruebas con fixtures sintéticos. | [CI](https://github.com/jorgeperezmateo/jorgeperezmateo/actions/workflows/web-quality.yml) |
| [Copias y recuperación verificada](projects/backup-recovery-lab/) | Backup local con manifiesto SHA-256; dos archivos restaurados con hashes idénticos y rechazo de copia corrupta, comprobados en Windows con datos ficticios. | [Validación local](projects/backup-recovery-lab/README.md#validación-local-22122026) · [CI](https://github.com/jorgeperezmateo/jorgeperezmateo/actions/workflows/web-quality.yml) |

Las fechas y el alcance de cada prueba se detallan en las evidencias enlazadas; el laboratorio de identidades incorpora pruebas offline del 22/12/2026. Estos proyectos son laboratorios personales, no infraestructura de producción; no incluyo información privada de empresas, usuarios ni servicios. Las pruebas de CI se consultan en sus respectivos workflows y no sustituyen una validación funcional completa.

## 🔎 Calidad y seguridad del código

- [PowerShell CI](https://github.com/jorgeperezmateo/jorgeperezmateo/actions/workflows/ci.yml): sintaxis, PSScriptAnalyzer y pruebas Pester en Windows.
- [Calidad web](https://github.com/jorgeperezmateo/jorgeperezmateo/actions/workflows/web-quality.yml): comprobaciones automáticas del portfolio.
- [Higiene de seguridad](https://github.com/jorgeperezmateo/jorgeperezmateo/actions/workflows/security-hygiene.yml): revisión básica de archivos versionados y posibles credenciales incrustadas.
- [CodeQL](https://github.com/jorgeperezmateo/jorgeperezmateo/actions/workflows/codeql.yml): análisis estático de seguridad de JavaScript/TypeScript en PR, cambios en `main` y semanalmente.
- Dependabot revisa semanalmente las actualizaciones de GitHub Actions.
- Pester genera informes NUnit XML y JaCoCo XML, un resumen de pruebas y cobertura en GitHub Actions e intenta publicar los XML generados como artefactos con una retención de 7 días.

**Alcance:** la detección de secretos es heurística y no sustituye un escáner especializado ni una revisión de seguridad. Las pruebas del runner no certifican el funcionamiento en todos los equipos Windows.

### Protección de `main` y flujo de contribución

La rama principal está protegida por el ruleset [Protect main](https://github.com/jorgeperezmateo/jorgeperezmateo/rules/30156921), activo sobre la rama predeterminada. Se bloquean los borrados y los force pushes; los cambios se integran mediante pull requests, con la rama actualizada respecto a `main`, las conversaciones de revisión resueltas y las siguientes comprobaciones obligatorias:

| Check obligatorio | Validación |
| --- | --- |
| `powershell-quality` | Sintaxis PowerShell, errores de PSScriptAnalyzer y pruebas Pester en Windows |
| `web-quality` | Pruebas automáticas del portfolio con Node.js |
| `security-hygiene` | Comprobación heurística de archivos versionados y posibles secretos |
| `Analyze JavaScript` | Análisis CodeQL de JavaScript/TypeScript con consultas de seguridad ampliadas |

Los cuatro workflows se ejecutan en pull requests dirigidos a `main`, también en cambios de documentación. No se requieren aprobaciones externas ordinarias (0), aunque el ruleset contempla una aprobación adicional para cambios no atribuidos cuando corresponda.

**Cómo contribuir:**

1. Actualizar la copia local de `main` y crear una rama específica (por ejemplo, `feature/...` o `docs/...`).
2. Realizar cambios acotados, revisar el diff y ejecutar las comprobaciones locales aplicables.
3. Publicar la rama y abrir una pull request con destino a `main`, describiendo los cambios y las pruebas.
4. Esperar los cuatro checks obligatorios, corregir los fallos, resolver las conversaciones y actualizar la rama si queda desfasada. Volver a validar tras los cambios.
5. Revisar la PR y fusionarla únicamente cuando GitHub permita la integración y el responsable autorice el cambio. No eludir las protecciones.

## 🎯 Próximos objetivos

Seguir desarrollándome en **administración de sistemas, infraestructura IT, redes, cloud y automatización**, combinando experiencia práctica con proyectos demostrables.

---

📫 **Contacto:** [LinkedIn](https://www.linkedin.com/in/jorge-perez-mateo-90a333305/) · [Email](mailto:jorgeperezmateo1@gmail.com)
