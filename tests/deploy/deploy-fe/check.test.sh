#!/usr/bin/env bash
set -euo pipefail
export GITHUB_OUTPUT
GITHUB_OUTPUT=$(mktemp)
trap 'rm -f "$GITHUB_OUTPUT"' EXIT
check=deploy/deploy-fe/check.sh
export USER_INPUT=ci PASSWORD_INPUT=ci
bash "$check"
reject() {
  local message
  if message=$(env "${@:2}" bash "$check"); then exit 1; fi
  [[ "$message" == *"$1"* ]]
}
together='Set vault-url, vault-role, and vault-secrets together'
reject "vault-role is required. $together" VAULT_URL=https://vault.example.com
reject "vault-url is required. $together" VAULT_ROLE=test
reject "vault-secrets is required. $together" VAULT_URL=https://vault.example.com VAULT_ROLE=test
reject 'Set the input username, or add an entry with the name AEGIS_REGISTRY_USERNAME to vault-secrets' USER_INPUT= AEGIS_REGISTRY_USERNAME=ambient
reject 'Set the input password, or add an entry with the name AEGIS_REGISTRY_PASSWORD to vault-secrets' PASSWORD_INPUT= AEGIS_REGISTRY_PASSWORD=ambient
export VAULT_URL=https://vault.example.com VAULT_ROLE=test
export VAULT_SECRETS='secret/data/app user | AEGIS_REGISTRY_USERNAME ; secret/data/app pass | AEGIS_REGISTRY_PASSWORD ;'
export AEGIS_REGISTRY_USERNAME=user AEGIS_REGISTRY_PASSWORD='a b&c'
USER_INPUT='' PASSWORD_INPUT='' bash "$check"
grep -Fxq 'username=user' "$GITHUB_OUTPUT"
grep -Fxq 'password=a b&c' "$GITHUB_OUTPUT"
: > "$GITHUB_OUTPUT"
bash "$check"
grep -Fxq 'password=ci' "$GITHUB_OUTPUT"
grep -Fxq 'username=ci' "$GITHUB_OUTPUT"
reject telegram-to TOKEN_INPUT=bot
export VAULT_SECRETS='secret/data/app bot | AEGIS_TELEGRAM_TOKEN ;
secret/data/app chat | AEGIS_TELEGRAM_TO'
: > "$GITHUB_OUTPUT"
AEGIS_TELEGRAM_TOKEN=bot AEGIS_TELEGRAM_TO=-123 bash "$check"
grep -Fxq 'token=bot' "$GITHUB_OUTPUT"
grep -Fxq 'to=-123' "$GITHUB_OUTPUT"
# One entry per line without ;, with LF and CRLF line ends. Each alias is on a line that is not the last.
list=$'secret/data/app user | AEGIS_REGISTRY_USERNAME\nsecret/data/app pass | AEGIS_REGISTRY_PASSWORD\nsecret/data/app bot | AEGIS_TELEGRAM_TOKEN\nsecret/data/app chat | AEGIS_TELEGRAM_TO\nsecret/data/app message | APP_MESSAGE\n'
for VAULT_SECRETS in "$list" "${list//$'\n'/$'\r\n'}" "${list//$'\n'/$' ;\r\n'}"; do
  : > "$GITHUB_OUTPUT"
  USER_INPUT='' PASSWORD_INPUT='' AEGIS_TELEGRAM_TOKEN=bot AEGIS_TELEGRAM_TO=-123 bash "$check"
  diff "$GITHUB_OUTPUT" - <<< $'username=user\npassword=a b&c\ntoken=bot\nto=-123'
done
# The key * does not set the credentials.
reject 'Set the input username' USER_INPUT= VAULT_SECRETS='secret/data/app *'
# An alias that is only a part of a longer name does not match.
reject username USER_INPUT= VAULT_SECRETS=$'secret/data/app user | AEGIS_REGISTRY_USERNAME_OLD\nsecret/data/app user | MY_AEGIS_REGISTRY_USERNAME\nsecret/data/app pass | AEGIS_REGISTRY_PASSWORD'
: > "$GITHUB_OUTPUT"
unset VAULT_URL VAULT_ROLE VAULT_SECRETS
PASSWORD_INPUT=$'first\nAEGIS_END\nsecond' bash "$check"
grep -Fxq 'password<<AEGIS_END_' "$GITHUB_OUTPUT"
grep -Fxq 'second' "$GITHUB_OUTPUT"
