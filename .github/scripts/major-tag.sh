#!/usr/bin/env bash
# Mencetak tag major (mis. v1) untuk tag rilis vX.Y.Z.
# Tag lain (pre-release seperti v1.3.0-rc.1, atau bukan semver) tidak mencetak apa pun.
set -euo pipefail

if [[ "${1:-}" =~ ^(v[0-9]+)\.[0-9]+\.[0-9]+$ ]]; then
  echo "${BASH_REMATCH[1]}"
fi
