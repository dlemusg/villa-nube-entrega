#!/usr/bin/env bash
# Clase 10 · Promover una versión a un entorno
# Cambia UNA línea (newTag) en entornos/ENTORNO/kustomization.yaml. Nada más.
# No toca el clúster: quien hace que el clúster cambie es Argo CD, cuando ve el commit.
#
# Uso, desde la raíz de tu repositorio de entrega:
#   bash scripts/promover.sh desarrollo 1.2.0
#   bash scripts/promover.sh produccion 1.2.0
#
# Lo usa el workflow "Promover versión" (.github/workflows/promover.yml), y también
# puedes correrlo en tu computador para ver qué cambiaría (después: git diff).
#
# Regla de la promoción: a produccion SOLO llega una versión que ya está en desarrollo.
set -euo pipefail
cd "$(dirname "$0")/.."

entorno="${1:-}"
version="${2:-}"

uso() { echo "Uso: bash scripts/promover.sh desarrollo|produccion VERSION   (ejemplo: 1.2.0)"; exit 2; }
[ -n "$entorno" ] && [ -n "$version" ] || uso

archivo="entornos/$entorno/kustomization.yaml"
if [ ! -f "$archivo" ]; then
  echo "✘ No existe el entorno '$entorno' ($archivo)."
  echo "  Entornos de este repositorio: $(ls entornos | tr '\n' ' ')"
  exit 2
fi

# Una versión tiene la forma 1.2.0 (números separados por puntos, como en las clases anteriores)
if ! echo "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'; then
  echo "✘ '$version' no parece una versión (se espera algo como 1.2.0)."
  exit 2
fi

# Lee la versión que dice un archivo de entorno
version_de() { sed -n 's/^[[:space:]]*newTag:[[:space:]]*"\{0,1\}\([^"]*\)"\{0,1\}[[:space:]]*$/\1/p' "$1" | head -1; }

actual="$(version_de "$archivo")"
if [ -z "$actual" ]; then
  echo "✘ No encontré la línea 'newTag:' en $archivo."
  exit 2
fi

# La regla: a producción solo pasa lo que ya está en desarrollo
if [ "$entorno" = "produccion" ] && [ -f entornos/desarrollo/kustomization.yaml ]; then
  en_desarrollo="$(version_de entornos/desarrollo/kustomization.yaml)"
  if [ "$en_desarrollo" != "$version" ]; then
    echo "✘ No se promueve $version a produccion: en desarrollo está $en_desarrollo."
    echo "  Primero promueve $version a desarrollo y compruébala allí."
    exit 1
  fi
fi

if [ "$actual" = "$version" ]; then
  echo "· $entorno ya tiene la versión $version. No hay nada que cambiar."
  exit 0
fi

# El cambio: una sola línea
sed -i.bak "s/^\([[:space:]]*newTag:[[:space:]]*\).*/\1\"$version\"/" "$archivo"
rm -f "$archivo.bak"

echo "✔ $entorno: $actual → $version  ($archivo)"
