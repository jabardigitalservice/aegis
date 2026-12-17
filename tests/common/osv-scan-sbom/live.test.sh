#!/usr/bin/env bash
set -euo pipefail

cd "$GITHUB_WORKSPACE"
fixture_dir=$(mktemp -d ./.osv-sbom-test.XXXXXX)
trap 'rm -rf "$fixture_dir"' EXIT

jq '.components[0] |= (.name = "lodash" | .version = "4.17.20" | .purl = "pkg:npm/lodash@4.17.20")' \
  tests/fixtures/osv-sbom/no-findings.cdx.json > "$fixture_dir/findings.cdx.json"
printf '{invalid JSON\n' > "$fixture_dir/malformed.cdx.json"

status=0
output=$(SBOM_PATH="$fixture_dir/findings.cdx.json" bash common/osv-scan-sbom/scan.sh 2>&1) || status=$?
printf '%s\n' "$output"
[[ $status == 1 && $output == *'lodash'* && $output == *'known vulnerabilities'* ]]

status=0
output=$(SBOM_PATH="$fixture_dir/malformed.cdx.json" bash common/osv-scan-sbom/scan.sh 2>&1) || status=$?
printf '%s\n' "$output"
[[ $status -ge 127 && $output == *'extraction failed on specified lockfile'* ]]
