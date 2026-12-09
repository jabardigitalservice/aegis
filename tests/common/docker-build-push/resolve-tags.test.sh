#!/usr/bin/env bash
# Uji aturan tag common/docker-build-push.
set -u
script="$(dirname "$0")/../../../common/docker-build-push/resolve-tags.sh"
fail=0

# expect_tags <nama kasus> <event> <ref> <daftar tag yang diharapkan>
expect_tags() {
  local got
  if ! got=$(EVENT_NAME=$2 REF_NAME=$3 SHA=abcdef1234567890 IMAGE=registry.test/app/web bash "$script" 2>&1); then
    echo "GAGAL $1: exit non-zero: $got"; fail=1; return
  fi
  if [ "$got" = "$4" ]; then echo "ok    $1"; else echo "GAGAL $1: dapat '$got', harap '$4'"; fail=1; fi
}

# expect_fail <nama kasus> <event> <ref>: harus exit non-zero dan menyebut ref-nya
expect_fail() {
  local got
  if got=$(EVENT_NAME=$2 REF_NAME=$3 SHA=abcdef1234567890 IMAGE=registry.test/app/web bash "$script" 2>&1); then
    echo "GAGAL $1: harusnya gagal, dapat '$got'"; fail=1; return
  fi
  if [[ "$got" == *"$3"* ]]; then echo "ok    $1"; else echo "GAGAL $1: pesan tidak menyebut '$3': $got"; fail=1; fi
}

expect_tags "release vX.Y.Z" release v1.2.3 "registry.test/app/web:1.2.3,registry.test/app/web:latest"
expect_fail "release bukan vX.Y.Z" release v1.2
expect_tags "push branch" push staging "registry.test/app/web:staging-abcdef1,registry.test/app/web:staging-latest"
expect_tags "branch dengan /" push feat/login "registry.test/app/web:feat-login-abcdef1,registry.test/app/web:feat-login-latest"
long=$(printf "a%.0s" {1..130}); cut=$(printf "a%.0s" {1..120})
expect_tags "branch panjang dipotong (tag maks 128 karakter)" push "$long" "registry.test/app/web:$cut-abcdef1,registry.test/app/web:$cut-latest"

exit $fail
