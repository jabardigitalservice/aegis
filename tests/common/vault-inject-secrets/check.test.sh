#!/usr/bin/env bash
# Tests the input and permission check of common/vault-inject-secrets.
set -u
script="$(dirname "$0")/../../../common/vault-inject-secrets/check.sh"
fail=0
export GITHUB_OUTPUT
GITHUB_OUTPUT=$(mktemp)
trap 'rm -f "$GITHUB_OUTPUT"' EXIT

url=https://vault.example.com
secrets='secret/data/web/staging harbor_password | HARBOR_PASSWORD'
token_url=https://token.example.com

# The mount is github, or AUTH_PATH if the caller sets it.
# run <url> <role> <secrets> <ID token URL; empty = not set, as on a runner without the permission>: prints stdout+stderr.
run() {
  env -u ACTIONS_ID_TOKEN_REQUEST_URL VAULT_URL="$1" AUTH_PATH="${AUTH_PATH-github}" ROLE="$2" SECRETS="$3" \
    ${4:+"ACTIONS_ID_TOKEN_REQUEST_URL=$4"} bash "$script" 2>&1
}

# expect_ok <case name> <run arguments...>
expect_ok() {
  local name=$1 got; shift
  if got=$(run "$@"); then echo "ok    $name"; else echo "FAIL  $name: non-zero exit: $got"; fail=1; fi
}

# expect_fail <case name> <text the message must contain> <run arguments...>
expect_fail() {
  local name=$1 needle=$2 got; shift 2
  if got=$(run "$@"); then
    echo "FAIL  $name: expected a failure, got '$got'"; fail=1; return
  fi
  if [[ "$got" == "::error::"*"$needle"* ]]; then echo "ok    $name"; else echo "FAIL  $name: the message does not contain '$needle': $got"; fail=1; fi
}

# expect_list <case name> <list that vault-action must get> <secrets>
expect_list() {
  local name=$1 want="secrets=$2" got
  : > "$GITHUB_OUTPUT"
  if ! got=$(run "$url" example-org "$3" "$token_url"); then echo "FAIL  $name: non-zero exit: $got"; fail=1; return; fi
  got=$(cat "$GITHUB_OUTPUT")
  if [ "$got" = "$want" ]; then echo "ok    $name"; else echo "FAIL  $name: want '$want', got '$got'"; fail=1; fi
}

expect_ok "complete inputs" "$url" web-staging "$secrets" "$token_url"

# vault-action splits the list only on ; and ignores empty entries.
expect_list "one entry per line without ;" 'secret/data/web/a k | A;secret/data/web/b k | B;' $'secret/data/web/a k | A\nsecret/data/web/b k | B\n'
expect_list "CRLF line ends without ;" 'secret/data/web/a k | A;secret/data/web/b k | B;' $'secret/data/web/a k | A\r\nsecret/data/web/b k | B\r\n'
expect_list "the form with ; and CRLF line ends" 'secret/data/web/a k | A ;;secret/data/web/b k | B ;;' $'secret/data/web/a k | A ;\r\nsecret/data/web/b k | B ;\r\n'
expect_list "blank lines" ';secret/data/web/a k | A;;  ;secret/data/web/b k | B' $'\nsecret/data/web/a k | A\n\n  \nsecret/data/web/b k | B'
expect_list "several entries on one line" 'secret/data/web/a k | A ; secret/data/web/b k | B;secret/data/web/c k | C' $'secret/data/web/a k | A ; secret/data/web/b k | B\nsecret/data/web/c k | C'

expect_fail "empty url" "url is required" "" web-staging "$secrets" "$token_url"
expect_fail "empty role" "role is required" "$url" "" "$secrets" "$token_url"
AUTH_PATH=' ' expect_fail "empty path" "path is required" "$url" web-staging "$secrets" "$token_url"
expect_fail "empty secrets" "secrets is required" "$url" web-staging "" "$token_url"
expect_fail "secrets with only blanks and semicolons" "secrets is required" "$url" web-staging $' ;\n\t;\n' "$token_url"
expect_fail "path without /data/" "'secret/web/staging'" "$url" web-staging 'secret/web/staging harbor_password | HARBOR_PASSWORD' "$token_url"
expect_fail "only the second path has no /data/" "'secret/web/tokens'" "$url" web-staging $'secret/data/web/staging a | A ;\n\tsecret/web/tokens b | B ;\n' "$token_url"
expect_fail "only the second path has no /data/, without ;" "'secret/web/tokens'" "$url" web-staging $'secret/data/web/staging a | A\r\n\tsecret/web/tokens b | B\r\n' "$token_url"
expect_fail "data only as part of a name" "'secret/data-web/staging'" "$url" web-staging 'secret/data-web/staging a | A' "$token_url"
expect_fail "no permission for an ID token" "id-token: write" "$url" web-staging "$secrets" ""

exit $fail
