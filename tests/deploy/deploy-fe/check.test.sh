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
reject vault-role VAULT_URL=https://vault.example.com
reject username USER_INPUT= AEGIS_REGISTRY_USERNAME=ambient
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
: > "$GITHUB_OUTPUT"
unset VAULT_URL VAULT_ROLE VAULT_SECRETS
PASSWORD_INPUT=$'first\nAEGIS_END\nsecond' bash "$check"
grep -Fxq 'password<<AEGIS_END_' "$GITHUB_OUTPUT"
grep -Fxq 'second' "$GITHUB_OUTPUT"
