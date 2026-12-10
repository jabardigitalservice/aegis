#!/usr/bin/env bash
# Tests the internal domain check: a file that contains an internal domain must be rejected.
set -u
script="$(cd "$(dirname "$0")/../.." && pwd)/.github/scripts/check-internal-domain.sh"
fail=0
# The domains are built from parts, so this file passes the check.
ds="digitalservice"".id"
jp="jabarprov"".go.id"

# expect <file content> <expected exit code> [text that must be in the output]
expect() {
  local repo out code
  repo=$(mktemp -d)
  git -C "$repo" init -q
  printf 'first line\n%s\n' "$1" > "$repo/example.md"
  git -C "$repo" add example.md
  out=$(cd "$repo" && bash "$script" 2>&1)
  code=$?
  rm -rf "$repo"
  if [ "$code" != "$2" ]; then
    echo "FAIL  '$1': exit $code, want $2"; echo "$out"; fail=1
  elif [ -n "${3:-}" ] && ! grep -qF -- "$3" <<<"$out"; then
    echo "FAIL  '$1': output does not contain '$3'"; echo "$out"; fail=1
  else
    echo "ok    '$1' -> exit $2"
  fi
}

expect "registry: registry.example.com" 0
expect "uses: jabardigitalservice/aegis/common/docker-build-push@v1" 0
expect "registry: harbor.$ds" 1 "example.md:2"
expect "see $ds" 1 "example.md:2"
expect "api.$(tr '[:lower:]' '[:upper:]' <<<"$jp")" 1 "example.md:2"

# Not a git repository: git grep fails, so the check must fail and not pass silently.
dir=$(mktemp -d)
if (cd "$dir" && GIT_CEILING_DIRECTORIES="$dir" bash "$script" >/dev/null 2>&1); then
  echo "FAIL  not a git repository: the check passed"; fail=1
else
  echo "ok    not a git repository -> fails"
fi
rm -rf "$dir"

exit $fail
