#!/usr/bin/env bash
set -euo pipefail

die() {
  printf '::error::%s\n' "$1"
  exit 1
}

case "${SBOM_PATH:-}" in
  '' | /*) die 'Set sbom to a file path relative to the job workspace.' ;;
esac

workspace=$(realpath "$GITHUB_WORKSPACE")
sbom=$(realpath "$workspace/$SBOM_PATH") || die 'The SBOM file does not exist.'
[[ $sbom == "$workspace/"* && -f $sbom && -r $sbom ]] ||
  die 'The SBOM must be a readable file inside the job workspace.'
[[ $sbom != *:* ]] || die 'The SBOM path cannot contain a colon.'

case "$SBOM_PATH" in
  *.cdx.json | bom.json | */bom.json) container_path=/sbom/bom.json ;;
  *.spdx.json) container_path=/sbom/input.spdx.json ;;
  *) die 'Use a CycloneDX (.cdx.json or bom.json) or SPDX (.spdx.json) JSON SBOM.' ;;
esac

# OSV-Scanner v2.7.1. Mount only the requested file and preserve the scanner's exit status.
exec docker run --rm --volume "$sbom:$container_path:ro" \
  ghcr.io/google/osv-scanner@sha256:a70ffffc2bfd33482953e5d6b64c6fcdb30239717a07b0f0d3ab2859ce3e4cde \
  scan source --lockfile "$container_path"
