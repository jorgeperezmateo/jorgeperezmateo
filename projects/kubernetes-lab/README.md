# Kubernetes: despliegue, escalado y recuperación

Laboratorio local con kind: dos réplicas HTTP Python, ConfigMap, Service ClusterIP, recursos limitados, probes y seguridad de pod restringida. No se exponen puertos públicos ni hay cargas productivas.

```mermaid
flowchart LR
  S[Service ClusterIP] --> P1[Pod 1]
  S --> P2[Pod 2]
  C[ConfigMap] --> P1
  C --> P2
  D[Deployment / ReplicaSet] --> P1
  D --> P2
```

El manifiesto JSON es un List de objetos Kubernetes. Las pruebas estáticas verifican coherencia y controles de seguridad. El workflow de calidad incluye un job separado para crear un clúster kind desechable del runner Linux, probar despliegue, HTTP, escalado 2→3, reposición de un pod, rollout y rollback. Consultar el [historial de CI](https://github.com/jorgeperezmateo/jorgeperezmateo/actions/workflows/web-quality.yml) para conocer el resultado real. La etiqueta de imagen es mutable; no equivale a reproducibilidad binaria total.

## Ejercicio local

Con Docker y kind ya instalados, desde un entorno propio con Bash:

```bash
kind create cluster --name jpm-demo --kubeconfig ./jpm-demo.kubeconfig
kubectl --kubeconfig ./jpm-demo.kubeconfig --context kind-jpm-demo apply -f manifest.json
kubectl --kubeconfig ./jpm-demo.kubeconfig --context kind-jpm-demo -n jpm-k8s-lab rollout status deployment/jpm-web
kubectl --kubeconfig ./jpm-demo.kubeconfig --context kind-jpm-demo -n jpm-k8s-lab port-forward --address 127.0.0.1 service/jpm-web 18080:8080
```

Abrir http://127.0.0.1:18080/index.html. Detener port-forward con Ctrl+C. El kubeconfig puede contener material de autenticación; mantenerlo fuera del repositorio. smoke.sh está reservado a CI y no usa el contexto habitual de kubectl. Tras confirmar que se trata del clúster desechable propio, eliminarlo si ya no se necesita con `kind delete cluster --name jpm-demo`.

Fuentes: [kind](https://kind.sigs.k8s.io/docs/user/quick-start/) y [Pod Security Standards](https://kubernetes.io/docs/concepts/security/pod-security-standards/). No se ha configurado NetworkPolicy ni probado un CNI con enforcement, TLS, almacenamiento persistente o alta disponibilidad entre nodos.


## Validación local (22/12/2026)

Prueba manual en Windows con Docker Desktop 4.103.0, Docker Engine 29.10.2, kind v0.33.0 y cliente kubectl v1.36.1. Clúster de un solo nodo desechable y contexto explícito. Resultados transcritos de las capturas del autor, sin publicar rutas personales ni kubeconfig.

| Comprobación | Resultado observado |
| --- | --- |
| Creación del clúster | Nodo control-plane Ready. |
| Despliegue inicial | Rollout completado, 2/2 réplicas disponibles, dos pods Running sin reinicios. |
| Acceso HTTP | Port-forward en loopback y página «JPM Kubernetes lab» visible en el navegador; no se registró el código HTTP en la prueba manual. |
| Escalado | 2 → 3 réplicas; tres pods Running y 1/1 Ready. |
| Reposición | Eliminación controlada de un pod y creación de otro por el ReplicaSet; tres pods Running y 1/1 Ready. |
| Actualización | `LAB_REVISION=v2` en la plantilla del Deployment, rollout exitoso y revisiones 1 y 2 en el historial. No se cambió la imagen. |
| Rollback | `rollout undo` completado; `set env --list` ya no mostró LAB_REVISION. |
| Estado final | 3/3 réplicas listas, 3 actualizadas y 3 disponibles; ReplicaSet de la revisión retirada con 0 réplicas; tres pods Running sin reinicios. |

Validación independiente del [CI del 22/12/2026](https://github.com/jorgeperezmateo/jorgeperezmateo/actions/runs/50999876867), que comprueba HTTP y el ciclo de actualización y recuperación. La prueba local demuestra el comportamiento del Deployment, no alta disponibilidad ante fallo de nodo, ausencia de interrupciones durante la actualización, ni producción. No se midió tiempo exacto de recuperación ni se repitió la comprobación HTTP tras el rollback.
