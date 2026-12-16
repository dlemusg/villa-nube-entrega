# Villa Nube · Repositorio de entrega

Este repositorio dice **qué versión de Villa Nube corre en cada entorno**. No tiene código de la aplicación: tiene la configuración que Argo CD aplica en el clúster. Es la **fuente de verdad**: si el clúster y este repositorio no coinciden, gana el repositorio.

Se creó a partir de la plantilla de la Clase 10 del curso Estud-IA · Nube Intermedio. Es un caso inventado: no uses datos personales reales.

## Qué hay aquí

```
base/                        lo que es IGUAL en todos los entornos (API + base de datos)
entornos/
  desarrollo/                se prueba primero · 1 copia · entra sin aprobación
    kustomization.yaml       ← newTag: la versión de este entorno
    configuracion.yaml       variables propias del entorno
  produccion/                lo que usa la ciudadanía · 2 copias · entra con aprobación
    kustomization.yaml
    configuracion.yaml
scripts/promover.sh          cambia la versión de un entorno (una línea)
.github/workflows/
  validar.yml                en cada cambio: ¿los entornos se arman y son Kubernetes válido?
  promover.yml               desarrollo → (aprobación) → produccion
docs/registro-de-promociones.md   tu evidencia
```

## Cómo llega un cambio a producción

1. Actions → **Promover versión** → *Run workflow* → escoge la versión y escribe el motivo.
2. El job **Promover a desarrollo** hace un commit en `entornos/desarrollo`. Argo CD lo aplica en el namespace `desarrollo` en menos de un minuto.
3. Pruebas desarrollo (`bash scripts/probar-entorno.sh desarrollo`, desde `clases/clase-10` del curso).
4. El job **Promover a produccion** espera. Quien está en la lista de revisores aprueba (*Approve and deploy*) o rechaza (*Reject*).
5. Si se aprueba, hace un commit en `entornos/produccion` y Argo CD lo aplica.

## Cómo se vuelve atrás

Con un commit, no con `kubectl`:

```bash
git pull
git log --oneline -5                 # busca el commit de la promoción
git revert --no-edit <COMMIT>        # crea un commit que deshace ese cambio
git push
```

Argo CD ve el commit nuevo y deja el entorno como estaba. Si cambias el clúster a mano, Argo CD lo devuelve a lo que dice Git (*self-heal*).

## Ver el resultado sin clúster

```bash
kubectl kustomize entornos/desarrollo
kubectl kustomize entornos/produccion
```
