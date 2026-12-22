#!/usr/bin/env bash
# Tests that the README and skill examples use the plugin's major version.
set -u
script="$(cd "$(dirname "$0")/../.." && pwd)/.github/scripts/check-doc-version.sh"
fail=0

# expect <file> <content> <expected exit code>, with plugin version 3.0.1
expect() {
  local repo out code
  repo=$(mktemp -d)
  git -C "$repo" init -q
  mkdir -p "$repo/.claude-plugin" "$repo/$(dirname "$1")"
  printf '{"version":"3.0.1"}' > "$repo/.claude-plugin/plugin.json"
  printf '%s\n' "$2" > "$repo/$1"
  git -C "$repo" add .
  out=$(cd "$repo" && bash "$script" 2>&1)
  code=$?
  rm -rf "$repo"
  if [ "$code" != "$3" ]; then
    echo "FAIL  $1 '$2': exit $code, want $3"; echo "$out"; fail=1
  else
    echo "ok    $1 '$2' -> exit $3"
  fi
}

# shellcheck disable=SC2016 # the backticks are file content
{
expect skills/aegis/SKILL.md 'Use `@v2` by default.' 1
expect skills/aegis/SKILL.md 'Use `@vX.Y.Z` to pin.' 0
}

use="uses: jabardigitalservice/aegis/common/docker-build-push"
expect README.md "$use@v3" 0
expect README.md "$use@v3.0.1" 0
expect README.md "$use@v2" 1
expect skills/aegis/assets/a.yml "$use@v2" 1
expect README.md "uses: actions/checkout@v7" 0
expect CHANGELOG.md "$use@v2" 0

exit $fail
