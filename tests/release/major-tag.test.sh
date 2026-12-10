#!/usr/bin/env bash
# Tests which major tag moves at a release.
set -u
script="$(dirname "$0")/../../.github/scripts/major-tag.sh"
fail=0

# expect <release tag> <expected major tag; empty = the major tag does not move>
expect() {
  local got
  got=$(bash "$script" "$1" 2>&1)
  if [ "$got" = "$2" ]; then echo "ok    $1 -> '$2'"; else echo "FAIL  $1: got '$got', want '$2'"; fail=1; fi
}

expect v1.2.3 v1
expect v12.0.10 v12
expect v1.3.0-rc.1 ""
expect 1.2.3 ""
expect latest ""

exit $fail
