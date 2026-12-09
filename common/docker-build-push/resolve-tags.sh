#!/usr/bin/env bash
# Mencetak daftar tag image (dipisah koma) dari event GitHub.
# Env: EVENT_NAME, REF_NAME, SHA, REGISTRY, IMAGE (tanpa host registry).
set -euo pipefail

case "$IMAGE" in
  "$REGISTRY"/*)
    echo "::error::Input image ditulis tanpa host registry, mis. '${IMAGE#"$REGISTRY"/}' (dapat '$IMAGE')"
    exit 1
    ;;
esac
ref="$REGISTRY/$IMAGE"

if [ "$EVENT_NAME" = release ]; then
  if ! printf '%s' "$REF_NAME" | grep -Eq '^v[0-9]+\.[0-9]+\.[0-9]+$'; then
    echo "::error::Tag release '$REF_NAME' harus berformat vX.Y.Z"
    exit 1
  fi
  version="${REF_NAME#v}"
  echo "$ref:$version,$ref:latest"
else
  # Tag Docker hanya boleh berisi [A-Za-z0-9_.-]; karakter lain (mis. "/") jadi "-".
  branch=$(printf '%s' "$REF_NAME" | tr -c 'A-Za-z0-9_.-' '-')
  # Tag maks 128 karakter: sisakan 8 untuk "-<sha7>".
  branch=${branch:0:120}
  echo "$ref:$branch-${SHA::7},$ref:$branch-latest"
fi
