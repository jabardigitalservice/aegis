#!/usr/bin/env bash
# Tests the cleanup of deploy/update-image-tag: the clone and the key and known_hosts files of clone.sh are removed.
set -u
script="$(cd "$(dirname "$0")/../../../deploy/update-image-tag" && pwd)/cleanup.sh"
fail=0
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT

ok() { echo "ok    $1"; }
bad() { echo "FAIL  $1: $2"; fail=1; }

temp="$root/runner-temp"; mkdir "$temp"
git init -q "$root/.aegis-update-image-tag.ab12"
touch "$temp/.aegis-update-image-tag.ab12.key" "$temp/.aegis-update-image-tag.ab12.known_hosts" \
  "$temp/.aegis-update-image-tag.cd34.key" "$temp/other-file"
if out=$(DIR="$root/.aegis-update-image-tag.ab12" RUNNER_TEMP="$temp" bash "$script" 2>&1) \
  && [ -z "$(find "$root" -name '.aegis-update-image-tag.ab12*')" ] \
  && [ -e "$temp/.aegis-update-image-tag.cd34.key" ] && [ -e "$temp/other-file" ]; then
  ok "the clone, its key, and its known_hosts file are removed, other files stay"
else
  bad "the clone and its files are removed" "$out; left: $(find "$root" -mindepth 1 | tr '\n' ' ')"
fi

# The clone failed: the folder is empty, and the files can be missing.
mkdir "$root/.aegis-update-image-tag.ef56"
if out=$(DIR="$root/.aegis-update-image-tag.ef56" RUNNER_TEMP="$temp" bash "$script" 2>&1) \
  && [ ! -e "$root/.aegis-update-image-tag.ef56" ]; then
  ok "a folder without a clone is removed"
else
  bad "a folder without a clone is removed" "$out"
fi

if out=$(DIR="$root/missing" RUNNER_TEMP="$temp" bash "$script" 2>&1); then
  ok "a missing folder is not an error"
else
  bad "a missing folder is not an error" "$out"
fi

exit $fail
