#!/usr/bin/env bash
# Mencetak daftar tag image (dipisah koma) dari event GitHub.
# Env: EVENT_NAME, REF_NAME, SHA, IMAGE.
set -euo pipefail

if [ "$EVENT_NAME" = release ]; then
  if ! printf '%s' "$REF_NAME" | grep -Eq '^v[0-9]+\.[0-9]+\.[0-9]+$'; then
    echo "::error::Tag release '$REF_NAME' harus berformat vX.Y.Z"
    exit 1
  fi
  version="${REF_NAME#v}"
  echo "$IMAGE:$version,$IMAGE:latest"
else
  # Tag Docker hanya boleh berisi [A-Za-z0-9_.-]; karakter lain (mis. "/") jadi "-".
  branch=$(printf '%s' "$REF_NAME" | tr -c 'A-Za-z0-9_.-' '-')
  # Tag maks 128 karakter: sisakan 8 untuk "-<sha7>".
  branch=${branch:0:120}
  echo "$IMAGE:$branch-${SHA::7},$IMAGE:$branch-latest"
fi
