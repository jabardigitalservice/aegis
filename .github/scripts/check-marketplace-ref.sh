#!/usr/bin/env bash
# Checks that the Claude Code marketplace installs the plugin from the major tag of the plugin's version.
# Without this, a major release leaves Claude Code users on the previous major tag.
# Usage: check-marketplace-ref.sh [marketplace.json] [plugin.json]
set -euo pipefail

root="$(dirname "$0")/../.."
marketplace="${1:-$root/.claude-plugin/marketplace.json}"
plugin="${2:-$root/.claude-plugin/plugin.json}"

ref=$(jq -r '.plugins[] | select(.name == "aegis") | .source.ref' "$marketplace")
version=$(jq -r '.version' "$plugin")
want="v${version%%.*}"

if [ "$ref" != "$want" ]; then
  echo "The marketplace ref is '$ref', but plugin version $version needs '$want'. Change \"ref\" in $marketplace." >&2
  exit 1
fi
echo "Marketplace ref $ref matches plugin version $version."
