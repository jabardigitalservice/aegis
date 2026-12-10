#!/usr/bin/env bash
# Prints the image tags (comma-separated) for the GitHub event.
# Env: EVENT_NAME, REF_NAME, SHA, REGISTRY, IMAGE (without the registry host).
set -euo pipefail

case "$IMAGE" in
  "$REGISTRY"/*)
    echo "::error::Write the image input without the registry host, for example '${IMAGE#"$REGISTRY"/}' (got '$IMAGE')"
    exit 1
    ;;
esac
ref="$REGISTRY/$IMAGE"

if [ "$EVENT_NAME" = release ]; then
  if ! printf '%s' "$REF_NAME" | grep -Eq '^v[0-9]+\.[0-9]+\.[0-9]+$'; then
    echo "::error::The release tag '$REF_NAME' must have the format vX.Y.Z"
    exit 1
  fi
  version="${REF_NAME#v}"
  echo "$ref:$version,$ref:latest"
else
  # A Docker tag can contain only [A-Za-z0-9_.-]. Other characters (for example "/") become "-".
  branch=$(printf '%s' "$REF_NAME" | tr -c 'A-Za-z0-9_.-' '-')
  # A tag has 128 characters at most. Keep 8 for "-<sha7>".
  branch=${branch:0:120}
  echo "$ref:$branch-${SHA::7},$ref:$branch-latest"
fi
