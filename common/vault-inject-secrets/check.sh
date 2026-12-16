#!/usr/bin/env bash
# Stops before the Vault login if an input is empty, a path has no /data/, or the job cannot get a GitHub ID token.
# Env: VAULT_URL, ROLE, SECRETS, ACTIONS_ID_TOKEN_REQUEST_URL (from the runner, only with id-token: write).
set -euo pipefail

die() { echo "::error::$*"; exit 1; }

# GitHub does not enforce `required` for the inputs of a composite action.
[ -n "$VAULT_URL" ] || die "url is required. Set it to the address of the Vault server, for example https://vault.example.com."
[ -n "$ROLE" ] || die "role is required. Set it to the Vault role for this repository."
# vault-action accepts a list without entries and then exports nothing.
[[ "$SECRETS" =~ [^[:space:]\;] ]] || die "secrets is required. Write one entry per line: <path> <key> | <ENV_NAME> ;"
# In the API, a KV v2 path always has /data/ after the mount. Without it, Vault answers only "403 (Forbidden)".
# A value from a repository variable can have CRLF line ends. vault-action accepts them, but awk reads \r as a field.
bad_path=$(awk -v RS=';' 'NF && $1 !~ "/data/" && !n++ { print $1 }' <<< "${SECRETS//$'\r'/}")
[ -z "$bad_path" ] || die "The path '$bad_path' in secrets has no /data/. Write /data/ after the mount, for example secret/data/web/staging for the secret web/staging in the mount secret."
# Without the permission, vault-action fails only after five tries, and its message does not name the fix.
[ -n "${ACTIONS_ID_TOKEN_REQUEST_URL:-}" ] || die "The job cannot get a GitHub ID token. Add 'id-token: write' and 'contents: read' to the permissions of the job."
