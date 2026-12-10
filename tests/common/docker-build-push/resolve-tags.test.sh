#!/usr/bin/env bash
# Tests the tag rules of common/docker-build-push.
set -u
script="$(dirname "$0")/../../../common/docker-build-push/resolve-tags.sh"
fail=0

# run <event> <ref> [image]: runs the script and prints stdout+stderr.
run() {
  EVENT_NAME=$1 REF_NAME=$2 SHA=abcdef1234567890 REGISTRY=registry.test IMAGE=${3:-app/web} bash "$script" 2>&1
}

# expect_tags <case name> <event> <ref> <expected tags>
expect_tags() {
  local got
  if ! got=$(run "$2" "$3"); then
    echo "FAIL  $1: non-zero exit: $got"; fail=1; return
  fi
  if [ "$got" = "$4" ]; then echo "ok    $1"; else echo "FAIL  $1: got '$got', want '$4'"; fail=1; fi
}

# expect_fail <case name> <text the message must contain> <run arguments...>
expect_fail() {
  local name=$1 needle=$2 got; shift 2
  if got=$(run "$@"); then
    echo "FAIL  $name: expected a failure, got '$got'"; fail=1; return
  fi
  if [[ "$got" == *"$needle"* ]]; then echo "ok    $name"; else echo "FAIL  $name: the message does not contain '$needle': $got"; fail=1; fi
}

expect_tags "release vX.Y.Z" release v1.2.3 "registry.test/app/web:1.2.3,registry.test/app/web:latest"
expect_fail "release not vX.Y.Z" v1.2 release v1.2
expect_tags "push branch" push staging "registry.test/app/web:staging-abcdef1,registry.test/app/web:staging-latest"
expect_tags "branch with /" push feat/login "registry.test/app/web:feat-login-abcdef1,registry.test/app/web:feat-login-latest"
long=$(printf "a%.0s" {1..130}); cut=$(printf "a%.0s" {1..120})
expect_tags "long branch is cut (tag has 128 characters at most)" push "$long" "registry.test/app/web:$cut-abcdef1,registry.test/app/web:$cut-latest"

expect_fail "image contains the registry host" "registry.test/app/web" push staging registry.test/app/web

exit $fail
