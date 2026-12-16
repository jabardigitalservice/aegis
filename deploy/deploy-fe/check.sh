#!/usr/bin/env bash
set -euo pipefail
die() { echo "::error::$1"; exit 1; }

if [[ -n ${VAULT_URL:-}${VAULT_ROLE:-}${VAULT_SECRETS:-} ]]; then
  [[ -n ${VAULT_URL:-} ]] || die "vault-url is required."
  [[ -n ${VAULT_ROLE:-} ]] || die "vault-role is required."
  [[ -n ${VAULT_SECRETS:-} ]] || die "vault-secrets is required."
fi

# Only consume environment variables explicitly mapped by this caller.
credential() {
  local name=$1 value=$2 alias=$3
  if [[ -z $value && ${VAULT_SECRETS:-} =~ \|[[:space:]]*${alias}[[:space:]]*(\;|$) ]]; then
    value=${!alias:-}
    [[ -n $value ]] || die "Vault returned no value for $alias."
  fi
  [[ $value != *$'\n'* && $value != *$'\r'* ]] || die "$name must be a single line."
  printf '%s=%s\n' "$name" "$value" >> "$GITHUB_OUTPUT"
  resolved=$value
}

credential username "$USER_INPUT" AEGIS_REGISTRY_USERNAME
[[ -n $resolved ]] || die "username is required."
credential password "$PASSWORD_INPUT" AEGIS_REGISTRY_PASSWORD
[[ -n $resolved ]] || die "password is required."
credential token "${TOKEN_INPUT:-}" AEGIS_TELEGRAM_TOKEN
token=$resolved
credential to "${TO_INPUT:-}" AEGIS_TELEGRAM_TO
[[ -z $token || -n $resolved ]] || die "telegram-to is required when telegram-token is set."
