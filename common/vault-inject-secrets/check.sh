#!/usr/bin/env bash
# Stops before the Vault login if an input is empty, a path has no /data/, or the job cannot get a GitHub ID token.
# Writes the list for vault-action to the output "secrets".
# Env: VAULT_URL, AUTH_PATH, ROLE, SECRETS, GITHUB_OUTPUT, ACTIONS_ID_TOKEN_REQUEST_URL (from the runner, only with id-token: write).
set -euo pipefail

die() { echo "::error::$*"; exit 1; }

# GitHub does not enforce `required` for the inputs of a composite action.
[ -n "$VAULT_URL" ] || die "url is required. Set it to the address of the Vault server, for example https://vault.example.com."
[ -n "$ROLE" ] || die "role is required. Set it to the Vault role of the organization."
# With an empty path, vault-action uses the mount jwt.
[[ "$AUTH_PATH" =~ [^[:space:]] ]] || die "path is required. Leave it out to use the mount github, or set it to the mount of the GitHub login in Vault."
# vault-action accepts a list without entries and then exports nothing.
[[ "$SECRETS" =~ [^[:space:]\;] ]] || die "secrets is required. Write one entry per line: <path> <key> | <ENV_NAME>"
# vault-action splits the list only on ; and ignores empty entries, so each line end becomes a ; on one line.
# A value from a repository variable can have CRLF line ends.
list=${SECRETS//$'\r'/}
list=${list//$'\n'/;}
# In the API, a KV v2 path always has /data/ after the mount. Without it, Vault answers only "403 (Forbidden)".
bad_path=$(awk -v RS=';' 'NF && $1 !~ "/data/" && !n++ { print $1 }' <<< "$list")
[ -z "$bad_path" ] || die "The path '$bad_path' in secrets has no /data/. Write /data/ after the mount, for example secret/data/web/staging for the secret web/staging in the mount secret."
# Without the permission, vault-action fails only after five tries, and its message does not name the fix.
[ -n "${ACTIONS_ID_TOKEN_REQUEST_URL:-}" ] || die "The job cannot get a GitHub ID token. Add 'id-token: write' and 'contents: read' to the permissions of the job."

echo "secrets=$list" >> "$GITHUB_OUTPUT"
