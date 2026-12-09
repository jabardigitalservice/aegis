#!/usr/bin/env bash
# Uji aturan tag common/docker-build-push.
set -u
script="$(dirname "$0")/../../../common/docker-build-push/resolve-tags.sh"
fail=0

# run <event> <ref> [image]: jalankan script, cetak stdout+stderr.
run() {
  EVENT_NAME=$1 REF_NAME=$2 SHA=abcdef1234567890 REGISTRY=registry.test IMAGE=${3:-app/web} bash "$script" 2>&1
}

# expect_tags <nama kasus> <event> <ref> <daftar tag yang diharapkan>
expect_tags() {
  local got
  if ! got=$(run "$2" "$3"); then
    echo "GAGAL $1: exit non-zero: $got"; fail=1; return
  fi
  if [ "$got" = "$4" ]; then echo "ok    $1"; else echo "GAGAL $1: dapat '$got', harap '$4'"; fail=1; fi
}

# expect_fail <nama kasus> <teks yang harus ada di pesan> <argumen run...>
expect_fail() {
  local name=$1 needle=$2 got; shift 2
  if got=$(run "$@"); then
    echo "GAGAL $name: harusnya gagal, dapat '$got'"; fail=1; return
  fi
  if [[ "$got" == *"$needle"* ]]; then echo "ok    $name"; else echo "GAGAL $name: pesan tidak menyebut '$needle': $got"; fail=1; fi
}

expect_tags "release vX.Y.Z" release v1.2.3 "registry.test/app/web:1.2.3,registry.test/app/web:latest"
expect_fail "release bukan vX.Y.Z" v1.2 release v1.2
expect_tags "push branch" push staging "registry.test/app/web:staging-abcdef1,registry.test/app/web:staging-latest"
expect_tags "branch dengan /" push feat/login "registry.test/app/web:feat-login-abcdef1,registry.test/app/web:feat-login-latest"
long=$(printf "a%.0s" {1..130}); cut=$(printf "a%.0s" {1..120})
expect_tags "branch panjang dipotong (tag maks 128 karakter)" push "$long" "registry.test/app/web:$cut-abcdef1,registry.test/app/web:$cut-latest"

expect_fail "image berisi host registry" "registry.test/app/web" push staging registry.test/app/web

exit $fail
