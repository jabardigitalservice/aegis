#!/usr/bin/env bash
# Prints the major tag (for example v1) for a release tag vX.Y.Z.
# For other tags (a pre-release such as v1.3.0-rc.1, or not semver), it prints nothing.
set -euo pipefail

if [[ "${1:-}" =~ ^(v[0-9]+)\.[0-9]+\.[0-9]+$ ]]; then
  echo "${BASH_REMATCH[1]}"
fi
