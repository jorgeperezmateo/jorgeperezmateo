# 👋 Hola, soy Jorge Pérez Mateo

### Técnico de Sistemas · Soporte IT · Redes · Automatización

📍 Valencia, España · [LinkedIn](https://www.linkedin.com/in/jorge-perez-mateo-90a333305/) · [Contacto](mailto:jorgeperezmateo1@gmail.com)

Soy técnico informático con experiencia en **soporte técnico, mantenimiento de sistemas, redes e infraestructura IT**. Me interesa resolver problemas reales, documentar soluciones y desarrollar herramientas que faciliten el trabajo diario.

Actualmente trabajo como **Técnico informático en INELCOM**. Anteriormente he trabajado en **Sercopi Levante**, realizando mantenimiento de equipos, redes, impresoras y soporte remoto y presencial, y en **Versión Digital**, con desarrollo y mantenimiento web, WordPress y Microsoft 365.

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

## 🚀 Proyectos

Estoy preparando documentación y repositorios públicos sobre:

| Área | Qué quiero mostrar |
| --- | --- |
| Automatización de Windows | Scripts de mantenimiento, diagnósticos y registros |
| Laboratorio de sistemas y redes | Configuraciones y resolución de incidencias reproducibles |
| Aplicaciones personales | Diseño, desarrollo y documentación de proyectos propios |
| Portfolio web | Mi experiencia, proyectos y evolución profesional |
| [Laboratorio de monitorización HTTP y Windows](projects/monitoring-lab/) | Docker Compose, Prometheus, Grafana, alertas y recuperación de incidencias |
| [Laboratorio Linux y Ansible](projects/ansible-lab/) | Gestión de configuración por SSH, roles, plantillas, idempotencia y corrección de desviaciones en dos nodos aislados |
| [Laboratorio Terraform e IaC](projects/terraform-lab/) | Plan, estado, configuración declarativa de Docker Compose, escalado y recuperación de deriva |

> Los repositorios se publicarán progresivamente. No incluyo información privada de empresas, usuarios ni servicios.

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
