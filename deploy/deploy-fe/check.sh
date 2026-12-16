#!/usr/bin/env bash
# Stops before the build if the Vault inputs are incomplete or a credential is missing.
# Writes the registry and Telegram credentials, from the inputs or from Vault, to the outputs username, password, token, and to.
# Env: VAULT_URL, VAULT_ROLE, VAULT_SECRETS, USER_INPUT, PASSWORD_INPUT, TOKEN_INPUT, TO_INPUT, GITHUB_OUTPUT, and from Vault AEGIS_REGISTRY_USERNAME, AEGIS_REGISTRY_PASSWORD, AEGIS_TELEGRAM_TOKEN, AEGIS_TELEGRAM_TO.
set -euo pipefail
die() { echo "::error::$1"; exit 1; }

if [[ -n ${VAULT_URL:-}${VAULT_ROLE:-}${VAULT_SECRETS:-} ]]; then
  together="Set vault-url, vault-role, and vault-secrets together, or leave all three empty."
  [[ -n ${VAULT_URL:-} ]] || die "vault-url is required. $together"
  [[ -n ${VAULT_ROLE:-} ]] || die "vault-role is required. $together"
  [[ -n ${VAULT_SECRETS:-} ]] || die "vault-secrets is required. $together"
fi

# Use an environment variable only if an entry in vault-secrets has its name.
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
[[ -n $username ]] || die "username is required. Set the input username, or add an entry with the name AEGIS_REGISTRY_USERNAME to vault-secrets."
[[ -n $password ]] || die "password is required. Set the input password, or add an entry with the name AEGIS_REGISTRY_PASSWORD to vault-secrets."
[[ -z $token || -n $to ]] || die "telegram-to is required with a Telegram token. Set the input telegram-to, or add an entry with the name AEGIS_TELEGRAM_TO to vault-secrets."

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
