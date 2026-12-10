#!/usr/bin/env bash
# Removes the clone in DIR, and the key and the known_hosts file that clone.sh wrote for it in RUNNER_TEMP.
# Env: DIR, RUNNER_TEMP.
set -euo pipefail

name=$(basename "$DIR")
rm -f "$RUNNER_TEMP/$name.key" "$RUNNER_TEMP/$name.known_hosts"
rm -rf "$DIR"
