# Laboratorio IaC con Terraform y Docker Compose

**Objetivo:** practicar el ciclo de vida declarativo de Terraform (variables, recursos, estado, plan, apply, drift, escalado y destroy) con infraestructura local desechable y sin cuentas cloud.

Terraform gestiona **archivos de configuración y contenido**, mediante el proveedor oficial `hashicorp/local`. Docker Compose es quien crea y elimina los contenedores y la red descritos por esos archivos. Terraform no administra directamente el motor Docker ni recibe su socket.

```mermaid
flowchart LR
  H[HCL: nodos y recursos] --> T[Terraform plan y apply]
  T --> S[Estado local]
  T --> M[Manifiesto Compose y HTML]
  M --> D[Docker Compose]
  D --> A[Nginx node1]
  D --> B[Nginx node2]
```

- Terraform 1.15.9 ([imagen oficial](https://hub.docker.com/r/hashicorp/terraform)); proveedor [local 2.9.1](https://registry.terraform.io/providers/hashicorp/local/2.9.1/docs/resources/file); NGINX 1.30.9-alpine.
- Versiones explícitas y no digests. El lock de proveedores se genera durante init y se conserva localmente (no se versiona en esta primera fase); no hay afirmación de reproducibilidad binaria total.
- Sin credenciales, puertos publicados, servicios cloud, acceso a archivos fuera del proyecto o socket Docker dentro de Terraform. El CLI y el proveedor pueden descargar dependencias al inicializar.
- Los archivos generados, planes y estado están ignorados por Git. No reutilizar el estado con infraestructura real ni modificar los archivos generados salvo durante la prueba controlada. Los planes y estado pueden incluir datos sensibles en proyectos reales.

## Iniciar desde Windows

Desde la raíz del repositorio, con Docker Desktop en modo Linux:

```powershell
cd projects/terraform-lab
function Invoke-LabTerraform {
    docker run --rm --mount "type=bind,source=$($PWD.Path),target=/lab" -w /lab hashicorp/terraform:1.15.9 @args
}
Invoke-LabTerraform init "-input=false"
Invoke-LabTerraform validate
Invoke-LabTerraform plan "-out=initial.tfplan"
```

En Windows PowerShell, pasar las opciones de Terraform entre comillas como se muestra arriba. El envoltorio de función puede separar argumentos sin comillas que contengan puntos (por ejemplo, un nombre de plan `.tfplan`), provocando un error de argumentos adicionales.

Revisar el plan: debe mostrar tres recursos a crear (dos páginas y un manifiesto). Aplicar únicamente tras revisar el plan:

```powershell
Invoke-LabTerraform apply "initial.tfplan"
docker compose -f generated/compose.json config --quiet
docker compose -f generated/compose.json up -d
docker compose -f generated/compose.json ps
Invoke-LabTerraform plan "-detailed-exitcode"
$LASTEXITCODE
```

La última salida esperada es 0: ningún cambio pendiente. Verificar los dos nodos HTTP desde la red privada:

```powershell
docker compose -f generated/compose.json exec -T node1 wget -qO- http://node1/
docker compose -f generated/compose.json exec -T node1 wget -qO- http://node2/
```

## Detectar una desviación y restaurarla

Alterar exclusivamente el HTML generado del laboratorio:

```powershell
Set-Content -Path generated/site/node1/index.html -Value DRIFT
Invoke-LabTerraform plan "-detailed-exitcode" "-out=repair.tfplan"
$LASTEXITCODE
```

Código esperado 2 (hay cambios; 1 significa error). El plan no escribe el HTML. Revisar y aplicar el plan guardado:

```powershell
Invoke-LabTerraform apply "repair.tfplan"
docker compose -f generated/compose.json up -d --force-recreate
docker compose -f generated/compose.json exec -T node1 wget -qO- http://node1/
```

Se recrean los contenedores para volver a montar los archivos restaurados; el recurso `local_file` puede reemplazar el archivo y un bind mount previo puede seguir apuntando al inodo anterior.

## Escalado declarativo

```powershell
Invoke-LabTerraform plan "-var=node_count=3" "-out=scale.tfplan"
Invoke-LabTerraform apply "scale.tfplan"
docker compose -f generated/compose.json up -d
docker compose -f generated/compose.json ps
Invoke-LabTerraform plan "-var=node_count=3" "-detailed-exitcode"
```

Se incorpora el nodo 3. Mantener el mismo valor de `node_count` en los planes siguientes; el predeterminado es 2.

## Parar y limpiar solo el laboratorio

Para parar conservando archivos y estado: `docker compose -f generated/compose.json down`.
Si se quiere eliminar además la configuración generada, parar Compose **antes** de destruir los archivos, revisar el plan de destrucción y ejecutar:

```powershell
Invoke-LabTerraform plan "-destroy" "-var=node_count=3" "-out=destroy.tfplan"
Invoke-LabTerraform apply "destroy.tfplan"
```

Si no se escaló a 3, usar el último número aplicado. No borrar manualmente el estado ni usar `docker system prune`. La carpeta de dependencias y planes puede permanecer; Docker Desktop puede detenerse si no se utiliza.

## Prueba continua

El workflow [Terraform lab integration](https://github.com/jorgeperezmateo/jorgeperezmateo/actions/workflows/terraform-lab.yml) usa un runner efímero, un nombre Compose exclusivo y comprueba init, formato, validate, plan, apply, convergencia, HTTP, drift, escalado y destrucción. El script `tests/smoke.sh` está reservado a un checkout limpio de CI. No ejecutarlo sobre un estado local existente.

## Resultados de validación (21/12/2026)

Ciclo comprobado en GitHub Actions sobre Linux y en Docker Desktop sobre Windows, con recursos exclusivos del laboratorio:

| Fase | Resultado observado |
| --- | --- |
| Init y validate | Proveedor local 2.9.1 instalado y configuración declarada válida. |
| Plan y apply iniciales | 3 recursos de archivo a crear, 0 a cambiar, 0 a destruir. Manifest generado y dos nodos Docker iniciados. |
| Convergencia | Segundo plan sin cambios. |
| Deriva controlada | Alteración del HTML de node1: plan de 1 recurso a recrear, 0 a cambiar, 0 a destruir; código de salida 2. |
| Recuperación | Apply restauró el archivo y Compose recreó los dos servicios. Se comprobó el contenido correcto de ambos nodos y un plan sin cambios. |
| Escalado | Variable de 2 a 3: 2 archivos añadidos y 1 destruido (sustitución del manifiesto, no destrucción de un servidor). Compose conservó los dos servicios existentes e inició el tercero. |
| Convergencia ampliada | node3 devolvió contenido HTML correcto y el plan con 3 nodos indicó que no había cambios. |
| Destrucción | Plan de 4 archivos a destruir, apply confirmó 4 destruidos y `state list` quedó vacío; Compose se detiene por separado antes de eliminar el manifiesto. |

La prueba CI también verifica la respuesta HTTP de cada nodo, la ausencia de escritura durante el plan de reparación y la eliminación de los cuatro archivos generados tras parar Compose. El error local de argumentos adicionales en PowerShell se resolvió entrecomillando las opciones (documentado en la puesta en marcha).

**Límites:** el estado Terraform acredita los archivos gestionados por el proveedor local, no el estado de los contenedores. El ciclo de Docker Compose es independiente; no se afirma gestión directa de máquinas virtuales, proveedores cloud ni infraestructura productiva. Los archivos de estado, planes, hashes de recursos y rutas personales no se publican. El lock de proveedores se conserva localmente (limitación de reproducibilidad indicada arriba).
