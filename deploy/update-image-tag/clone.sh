#!/usr/bin/env bash
# Clones one branch of the manifest repository into DIR over SSH with the deploy key, depth 1. The key and the known_hosts
# file go into RUNNER_TEMP with the name of DIR, so cleanup.sh finds them. The clone keeps the SSH command for the fetch and the push.
# Env: HOST (empty: gitlab.com), REPOSITORY, SSH_KEY, KNOWN_HOSTS, BRANCH, DIR, RUNNER_TEMP.
set -euo pipefail

die() { echo "::error::$*"; exit 1; }

# A GIT_SSH_COMMAND or GIT_SSH of the caller replaces core.sshCommand, and with it the deploy key and the host check.
unset GIT_SSH_COMMAND GIT_SSH

host=$(tr '[:upper:]' '[:lower:]' <<< "${HOST:-gitlab.com}")
[[ "$host" =~ ^[a-z0-9.-]+$ ]] || die "host must be a host name, for example gitlab.com. It is '$HOST'."
project=${REPOSITORY%.git}
segment='[A-Za-z0-9_][A-Za-z0-9_.-]*'
[[ "$project" =~ ^$segment(/$segment)+$ ]] \
  || die "repository must be the project path, for example group/manifests. It is '$REPOSITORY'."

key="$RUNNER_TEMP/$(basename "$DIR").key"
known_hosts="$RUNNER_TEMP/$(basename "$DIR").known_hosts"
# A key from a secret can have CR characters, spaces at the line ends, or empty lines. ssh rejects such a key.
(umask 077 && tr -d '\r' <<< "$SSH_KEY" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e '/^$/d' > "$key")
if [ -n "$KNOWN_HOSTS" ]; then
  printf '%s\n' "$KNOWN_HOSTS" > "$known_hosts"
else
  HOST_NAME=$host awk '$1 == ENVIRON["HOST_NAME"]' "$(dirname "$0")/known_hosts" > "$known_hosts"
  [ -s "$known_hosts" ] || die "known-hosts is required for $host. The action has the host keys of gitlab.com and github.com only."
fi

# -F /dev/null: no ssh config of the runner (other keys, host name, port, proxy). Only the deploy key and the host keys above.
# ssh splits the value of UserKnownHostsFile at spaces, so the path has its own double quotes.
ssh_command="ssh -F /dev/null -i '$key' -o IdentitiesOnly=yes -o 'UserKnownHostsFile=\"$known_hosts\"' -o GlobalKnownHostsFile=/dev/null -o StrictHostKeyChecking=yes"
git clone -q --depth 1 --branch "$BRANCH" -c core.sshCommand="$ssh_command" "ssh://git@$host/$project.git" "$DIR" \
  || die "Could not clone branch $BRANCH of $project from $host. Make sure that the deploy key has access to the repository."
