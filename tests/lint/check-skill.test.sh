#!/usr/bin/env bash
# Tests the skill check: conflict markers and unreadable skill frontmatter must be rejected.
set -u
script="$(cd "$(dirname "$0")/../.." && pwd)/.github/scripts/check-skill.sh"
fail=0
# The markers are built from parts, so this file passes the check.
start="<<<<""<<< HEAD"
end=">>>>"">>> origin/main"
ok=$'---\nname: demo\ndescription: Use for demos.\n---\n'

# expect <label> <SKILL.md content> <expected exit code> [other file content]
expect() {
  local repo out code
  repo=$(mktemp -d)
  git -C "$repo" init -q
  mkdir -p "$repo/skills/demo"
  printf '%s\n' "$2" > "$repo/skills/demo/SKILL.md"
  printf '%s\n' "${4:-text}" > "$repo/notes.md"
  git -C "$repo" add .
  out=$(cd "$repo" && bash "$script" 2>&1)
  code=$?
  rm -rf "$repo"
  if [ "$code" != "$3" ]; then
    echo "FAIL  $1: exit $code, want $3"; echo "$out"; fail=1
  else
    echo "ok    $1 -> exit $3"
  fi
}

expect "valid skill" "$ok" 0
expect "conflict start marker" "$ok" 1 "$start"
expect "conflict end marker" "$ok" 1 "$end"
expect "markers in the frontmatter" $'---\nname: demo\n'"$start"$'\ndescription: a\n---' 1
expect "invalid YAML" $'---\nname: demo\ndescription: a: b\n---' 1
expect "no description" $'---\nname: demo\n---' 1
expect "no frontmatter" "# Demo" 1

# Not a git repository: the check must fail and not pass silently.
dir=$(mktemp -d)
if (cd "$dir" && GIT_CEILING_DIRECTORIES="$dir" bash "$script" >/dev/null 2>&1); then
  echo "FAIL  not a git repository: the check passed"; fail=1
else
  echo "ok    not a git repository -> fails"
fi
rm -rf "$dir"

exit $fail
