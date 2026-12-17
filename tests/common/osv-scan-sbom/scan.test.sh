#!/usr/bin/env bash
set -euo pipefail

action_script=$(cd "$(dirname "$0")/../../.." && pwd)/common/osv-scan-sbom/scan.sh
temp_dir=$(mktemp -d)
trap 'rm -rf "$temp_dir"' EXIT
export GITHUB_WORKSPACE="$temp_dir/project"
export PATH="$temp_dir/bin:$PATH"
mkdir -p "$GITHUB_WORKSPACE/build output" "$temp_dir/bin"
touch "$GITHUB_WORKSPACE/build output/report.cdx.json" "$temp_dir/outside.cdx.json"
ln -s "$temp_dir/outside.cdx.json" "$GITHUB_WORKSPACE/linked.cdx.json"

cat > "$temp_dir/bin/docker" <<'EOF'
#!/usr/bin/env bash
printf '<%s>\n' "$@"
exit "${SCANNER_EXIT:-0}"
EOF
chmod +x "$temp_dir/bin/docker"

output=$(SBOM_PATH='build output/report.cdx.json' bash "$action_script")
[[ $output == *"<$GITHUB_WORKSPACE/build output/report.cdx.json:/sbom/bom.json:ro>"* ]]
[[ $output == *'</sbom/bom.json>'* ]]
printf '%s\n' 'ok    passes only the selected SBOM to the scanner'

for status in 1 127; do
  result=0
  SCANNER_EXIT=$status SBOM_PATH='build output/report.cdx.json' bash "$action_script" >/dev/null || result=$?
  [[ $result == "$status" ]]
done
printf '%s\n' 'ok    scanner findings and errors propagate'

for path in '' 'missing.cdx.json' '../outside.cdx.json' 'linked.cdx.json'; do
  result=0
  output=$(SBOM_PATH=$path bash "$action_script" 2>&1) || result=$?
  [[ $result == 1 && $output == ::error::* ]]
done
printf '%s\n' 'ok    missing or out-of-workspace SBOMs fail before the scan'
