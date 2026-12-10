#!/usr/bin/env bash
# Removes the clone in DIR, and the SSH key files and the token file that actions/checkout wrote for it in RUNNER_TEMP.
# Env: DIR, RUNNER_TEMP. The post step of actions/checkout removes these files only if the clone still exists.
set -euo pipefail

if [ -d "$DIR/.git" ]; then
  # core.sshCommand: -i "$RUNNER_TEMP/<id>" ... "UserKnownHostsFile=$RUNNER_TEMP/<id>_known_hosts"
  # includeIf.<gitdir>.path: <RUNNER_TEMP or /github/runner_temp>/git-credentials-<id>.config (the token of the workflow)
  # shellcheck disable=SC2016 # $RUNNER_TEMP is literal text in core.sshCommand.
  files=$({
    git -C "$DIR" config --local --get core.sshCommand | grep -o '\$RUNNER_TEMP/[A-Za-z0-9_.-]*'
    git -C "$DIR" config --local --get-regexp '^includeIf\..*\.path$' | grep -o '[A-Za-z0-9_.-]*$'
  } || true)
  for file in $files; do
    name=${file##*/}
    # Only a plain file name, so rm stays in RUNNER_TEMP.
    if [ -n "$name" ]; then rm -f "$RUNNER_TEMP/$name"; fi
  done
fi
rm -rf "$DIR"
