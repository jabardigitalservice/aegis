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
  if [[ -z $value && ${VAULT_SECRETS:-} =~ \|[[:space:]]*${alias}[[:space:]]*(\;|$'\n'|$) ]]; then
    value=${!alias:-}
    [[ -n $value ]] || die "Vault returned no value for $alias."
  fi
  printf -v "$name" '%s' "$value"
}

credential username "$USER_INPUT" AEGIS_REGISTRY_USERNAME
credential password "$PASSWORD_INPUT" AEGIS_REGISTRY_PASSWORD
credential token "${TOKEN_INPUT:-}" AEGIS_TELEGRAM_TOKEN
credential to "${TO_INPUT:-}" AEGIS_TELEGRAM_TO
[[ -n $username ]] || die "username is required."
[[ -n $password ]] || die "password is required."
[[ -z $token || -n $to ]] || die "telegram-to is required when telegram-token is set."

# Keep multiline credentials intact without allowing extra output records.
for name in username password token to; do
  value=${!name}
  if [[ $value == *$'\n'* || $value == *$'\r'* ]]; then
    delimiter=AEGIS_END
    while [[ $value == *"$delimiter"* ]]; do delimiter+=_; done
    printf '%s<<%s\n%s\n%s\n' "$name" "$delimiter" "$value" "$delimiter"
  else
    printf '%s=%s\n' "$name" "$value"
  fi
done >> "$GITHUB_OUTPUT"
