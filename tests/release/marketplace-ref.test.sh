#!/usr/bin/env bash
# Tests that the Claude Code marketplace ref follows the plugin's major version.
set -u
script="$(dirname "$0")/../../.github/scripts/check-marketplace-ref.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail=0

# expect <marketplace ref> <plugin version> <expected exit code: 0 = match>
expect() {
  printf '{"plugins":[{"name":"aegis","source":{"source":"github","repo":"x/y","ref":"%s"}}]}' "$1" > "$tmp/m.json"
  printf '{"name":"aegis","version":"%s"}' "$2" > "$tmp/p.json"
  bash "$script" "$tmp/m.json" "$tmp/p.json" >/dev/null 2>&1
  local got=$?
  if [ "$got" = "$3" ]; then echo "ok    ref $1, version $2 -> exit $3"; else echo "FAIL  ref $1, version $2: exit $got, want $3"; fail=1; fi
}

expect v3 3.0.0 0
expect v3 3.4.1 0
expect v2 3.0.0 1
expect v4 3.0.0 1
expect v3.0.0 3.0.0 1
expect main 3.0.0 1

exit $fail
