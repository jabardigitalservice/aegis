#!/usr/bin/env bash
# Tests the cleanup of deploy/update-image-tag: the clone and the SSH key files of actions/checkout are removed.
set -u
script="$(cd "$(dirname "$0")/../../../deploy/update-image-tag" && pwd)/cleanup.sh"
fail=0
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT

ok() { echo "ok    $1"; }
bad() { echo "FAIL  $1: $2"; fail=1; }

# A clone with core.sshCommand in the form that actions/checkout writes, and its key files in RUNNER_TEMP.
temp="$root/runner-temp"; mkdir "$temp"
touch "$temp/7f3c-key" "$temp/7f3c-key_known_hosts" "$temp/git-credentials-9a1b.config" "$temp/other-file"
git init -q "$root/clone"
# shellcheck disable=SC2016 # $RUNNER_TEMP stays literal, as actions/checkout writes it.
git -C "$root/clone" config --local core.sshCommand \
  '"/usr/bin/ssh" -i "$RUNNER_TEMP/7f3c-key" -o StrictHostKeyChecking=yes -o CheckHostIP=no -o "UserKnownHostsFile=$RUNNER_TEMP/7f3c-key_known_hosts"'
# The token file of actions/checkout, for the runner and for a container job.
git -C "$root/clone" config --local "includeIf.gitdir:$root/clone/.git.path" "$temp/git-credentials-9a1b.config"
git -C "$root/clone" config --local "includeIf.gitdir:/github/workspace/clone/.git.path" /github/runner_temp/git-credentials-9a1b.config
if out=$(DIR="$root/clone" RUNNER_TEMP="$temp" bash "$script" 2>&1) && [ ! -e "$root/clone" ] \
  && [ ! -e "$temp/7f3c-key" ] && [ ! -e "$temp/7f3c-key_known_hosts" ] && [ ! -e "$temp/git-credentials-9a1b.config" ] \
  && [ -e "$temp/other-file" ]; then
  ok "the clone, its key files, and its token file are removed, other files stay"
else
  bad "the clone and its key files are removed" "$out; left: $(find "$root" -mindepth 1 | tr '\n' ' ')"
fi

# actions/checkout failed before the clone: the folder has no .git.
mkdir "$root/empty"
if out=$(DIR="$root/empty" RUNNER_TEMP="$temp" bash "$script" 2>&1) && [ ! -e "$root/empty" ]; then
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
