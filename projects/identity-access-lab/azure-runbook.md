# Azure y Microsoft Entra ID: preparación y comprobación

Estado: diseño y pruebas offline completados; base cloud real preparada en un tenant personal (dos grupos de recursos vacíos y dos grupos de seguridad sin miembros); dos asignaciones directas Reader verificadas en portal (24/12/2026) y ninguna asignación cruzada observada; ningún despliegue Bicep ni autorización efectiva con usuarios verificada. No se conecta el dominio AD DS `jpm-lab.test` a Internet ni se sincroniza con Entra.

## 1. Pruebas sin cuenta cloud

Desde la raíz del repositorio, con Node.js >= 22:

```bash
node --test projects/identity-access-lab/azure-readiness.test.cjs
```

Bicep CLI independiente, sin inicio de sesión (CI fija versión y verifica SHA-256):

```bash
bicep build projects/identity-access-lab/azure-reader.bicep --stdout --no-restore > azure-reader.local.json
node projects/identity-access-lab/azure-readiness.cjs --template azure-reader.local.json
```

La plantilla compilada solo puede contener una asignación Reader a un grupo, a ámbito del grupo de recursos. La compilación no concede permisos ni demuestra que Azure acepte un despliegue. Eliminar el JSON local cuando ya no se necesite; no incluirlo en commits.

## 2. Práctica real opcional, base preparada

Requisitos: tenant personal dedicado y autorizado, suscripción de laboratorio ya existente, Azure CLI y Node.js. No utilizar cuentas laborales, no activar trials ni crear recursos facturables automáticamente. Revisar condiciones de elegibilidad, renovación, límites y facturación antes de activar cualquier servicio. Entra, Azure RBAC e Intune son productos distintos; la licencia necesaria depende del ejercicio.

En portal.azure.com y entra.microsoft.com, comprobar el tenant y suscripción explícitamente. Solo utilizar identidades ficticias y grupos de seguridad dedicados. La práctica propuesta utiliza `rg-lab-support` y `rg-lab-monitoring`, sin VMs ni almacenamiento. Se verificó su existencia en portal el 23/12/2026, junto con los grupos de seguridad LAB-Helpdesk y LAB-Observability. Si no existen en una futura ejecución, parar: crearlos y asignar permisos queda fuera del procedimiento de lectura. Para la prueba Reader, una asignación real requiere autorización específica del entorno y ámbito; no ejecutar despliegues automáticamente.

### Evidencia de portal y procedimiento CLI

Se verificaron LAB-Helpdesk → rg-lab-support y LAB-Observability → rg-lab-monitoring con Reader directo, sin condiciones. Check access mostró cero asignaciones actuales de rol y de denegación para cada grupo en el ámbito contrario. No equivale a una prueba de inicio de sesión ni de autorización de usuarios. La ejecución CLI siguiente permanece pendiente.

### Inspección de solo lectura (PowerShell, tras autenticarse manualmente en la cuenta personal)

Introducir los IDs esperados, obtenidos previamente del portal autorizado, sin publicarlos. El bloque aborta si la sesión activa no corresponde a ese contexto, si una consulta falla o si el grupo no es de seguridad. Las respuestas se pasan en memoria al evaluador; no guardar ni publicar los IDs o la salida bruta.

```powershell
$ErrorActionPreference = 'Stop'
$tenant = Read-Host 'ID del tenant personal de laboratorio'
$sub = Read-Host 'ID de la suscripcion de laboratorio'
$group = Read-Host 'Object ID del grupo Entra dedicado'
$rg = 'rg-lab-support' # o rg-lab-monitoring
foreach ($id in @($tenant, $sub, $group)) {
    if ($id -notmatch '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$') {
        throw 'ID no valido'
    }
}
function Read-AzJson {
    param([string[]]$Arguments)
    $raw = & az @Arguments --only-show-errors --output json
    if ($LASTEXITCODE -ne 0) { throw 'Consulta Azure fallida; detener' }
    $raw -join "`n"
}
$account = Read-AzJson -Arguments @('account','show') | ConvertFrom-Json
if ($account.tenantId -ne $tenant -or $account.id -ne $sub -or $account.state -ne 'Enabled') {
    throw 'Contexto incorrecto; detener sin cambiar la sesion'
}
$scope = "/subscriptions/$sub/resourceGroups/$rg"
$resource = Read-AzJson -Arguments @('group','show','--name',$rg,'--subscription',$sub) | ConvertFrom-Json
if ($resource.id -ne $scope) { throw 'Ambito incorrecto' }
$identity = Read-AzJson -Arguments @('ad','group','show','--group',$group,'--subscription',$sub) | ConvertFrom-Json
if ($identity.id -ne $group -or $identity.securityEnabled -ne $true) {
    throw 'Grupo de seguridad incorrecto'
}
$roles = @(Read-AzJson -Arguments @('role','assignment','list','--assignee-object-id',$group,'--scope',$scope,'--include-inherited','--fill-principal-name','false','--subscription',$sub) | ConvertFrom-Json)
$snapshot = @{
    expected = @{tenantId=$tenant; subscriptionId=$sub; groupObjectId=$group; resourceGroup=$rg}
    account = @{tenantId=$account.tenantId; id=$account.id; state=$account.state}
    resourceGroup = @{id=$resource.id}
    group = @{id=$identity.id; securityEnabled=$identity.securityEnabled}
    assignments = @($roles | ForEach-Object {
        @{principalId=$_.principalId; principalType=$_.principalType; roleDefinitionId=$_.roleDefinitionId; scope=$_.scope; condition=$_.condition}
    })
}
$snapshot | ConvertTo-Json -Depth 10 -Compress | node projects/identity-access-lab/azure-readiness.cjs --snapshot -
```

Salida esperada tras una asignación autorizada: `MATCHED_DIRECT_READER` (una asignación directa Reader, cero inesperadas en los datos recibidos). Si no existe: `READER_ABSENT`. Para herencias, roles adicionales, condiciones o duplicados: `REVIEW_REQUIRED`. Si el contexto o los datos no coinciden: abortar y revisar; no corregir automáticamente.

Este evaluador comprueba únicamente el conjunto de asignaciones devuelto para el grupo y ámbito consultados. No verifica exhaustividad de una captura, membresías transitivas, permisos por otras identidades, roles PIM, deny assignments, políticas ni autorización efectiva. El bloque de consultas todavía no se ha ejecutado contra Azure real.

## 3. Evidencias futuras y ampliación

- Comprobar pertenencia de usuarios de prueba a los grupos ficticios.
- Con una identidad Reader, verificar acceso a metadatos de su ámbito y ausencia de acceso al otro ámbito mediante comprobaciones de permisos, sin intentar modificar recursos existentes.
- Conservar únicamente resultados anonimizados; registrar qué se comprobó realmente.
- Retirar asignaciones y cuentas de prueba al terminar, tras verificar el destino.
- Intune: diseñar una segunda fase con un dispositivo desechable y una licencia válida; no inscribir el equipo personal ni cambiar el laboratorio AD ya validado. La sincronización híbrida requerirá una arquitectura separada, evaluación de identidad y red, y autorización del tenant; no reutilizar automáticamente el sufijo local.

Referencias oficiales:
- [Crear tenant Entra](https://learn.microsoft.com/en-us/entra/fundamentals/create-new-tenant)
- [Azure CLI: role assignment](https://learn.microsoft.com/en-us/cli/azure/role/assignment)
- [Bicep CLI](https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/bicep-cli)
- [Prueba de Intune](https://learn.microsoft.com/en-us/intune/intune-service/fundamentals/free-trial-sign-up)
