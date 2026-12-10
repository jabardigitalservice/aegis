#!/usr/bin/env bash
# Uji penjaga domain internal: file yang menyebut domain internal harus ditolak.
set -u
script="$(cd "$(dirname "$0")/../.." && pwd)/.github/scripts/check-internal-domain.sh"
fail=0
# Domain disusun dari potongan supaya file ini sendiri lolos penjaga.
ds="digitalservice"".id"
jp="jabarprov"".go.id"

# expect <isi file> <exit code yang diharapkan> [teks yang harus muncul di output]
expect() {
  local repo out code
  repo=$(mktemp -d)
  git -C "$repo" init -q
  printf 'baris pertama\n%s\n' "$1" > "$repo/contoh.md"
  git -C "$repo" add contoh.md
  out=$(cd "$repo" && bash "$script" 2>&1)
  code=$?
  rm -rf "$repo"
  if [ "$code" != "$2" ]; then
    echo "GAGAL '$1': exit $code, harap $2"; echo "$out"; fail=1
  elif [ -n "${3:-}" ] && ! grep -qF -- "$3" <<<"$out"; then
    echo "GAGAL '$1': output tanpa '$3'"; echo "$out"; fail=1
  else
    echo "ok    '$1' -> exit $2"
  fi
}

expect "registry: registry.example.com" 0
expect "uses: jabardigitalservice/aegis/common/docker-build-push@v1" 0
expect "registry: harbor.$ds" 1 "contoh.md:2"
expect "lihat $ds" 1 "contoh.md:2"
expect "api.$(tr '[:lower:]' '[:upper:]' <<<"$jp")" 1 "contoh.md:2"

# Bukan repo git: git grep error, penjaga harus gagal, bukan lolos diam-diam.
dir=$(mktemp -d)
if (cd "$dir" && GIT_CEILING_DIRECTORIES="$dir" bash "$script" >/dev/null 2>&1); then
  echo "GAGAL bukan repo git: penjaga lolos"; fail=1
else
  echo "ok    bukan repo git -> gagal"
fi
rm -rf "$dir"

exit $fail
