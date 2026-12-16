#!/usr/bin/env bash
# Tests the input and permission check of common/vault-inject-secrets.
set -u
script="$(dirname "$0")/../../../common/vault-inject-secrets/check.sh"
fail=0

url=https://vault.example.com
secrets='secret/data/web/staging harbor_password | HARBOR_PASSWORD'
token_url=https://token.example.com

# run <url> <role> <secrets> <ID token URL>: runs the script and prints stdout+stderr.
run() {
  VAULT_URL=$1 ROLE=$2 SECRETS=$3 ACTIONS_ID_TOKEN_REQUEST_URL=$4 bash "$script" 2>&1
}

# expect_fail <case name> <text the message must contain> <run arguments...>
expect_fail() {
  local name=$1 needle=$2 got; shift 2
  if got=$(run "$@"); then
    echo "FAIL  $name: expected a failure, got '$got'"; fail=1; return
  fi
  if [[ "$got" == "::error::"*"$needle"* ]]; then echo "ok    $name"; else echo "FAIL  $name: the message does not contain '$needle': $got"; fail=1; fi
}

if got=$(run "$url" web-staging "$secrets" "$token_url"); then
  echo "ok    complete inputs"
else
  echo "FAIL  complete inputs: non-zero exit: $got"; fail=1
fi

expect_fail "empty url" "url is required" "" web-staging "$secrets" "$token_url"
expect_fail "empty role" "role is required" "$url" "" "$secrets" "$token_url"
expect_fail "empty secrets" "secrets is required" "$url" web-staging "" "$token_url"
expect_fail "secrets with only blanks and semicolons" "secrets is required" "$url" web-staging $' ;\n\t;\n' "$token_url"
expect_fail "no permission for an ID token" "id-token: write" "$url" web-staging "$secrets" ""

if got=$(env -u ACTIONS_ID_TOKEN_REQUEST_URL VAULT_URL="$url" ROLE=web-staging SECRETS="$secrets" bash "$script" 2>&1); then
  echo "FAIL  unset ID token URL: expected a failure, got '$got'"; fail=1
elif [[ "$got" == *"id-token: write"* ]]; then
  echo "ok    unset ID token URL"
else
  echo "FAIL  unset ID token URL: $got"; fail=1
fi

exit $fail
