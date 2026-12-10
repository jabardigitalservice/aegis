#!/usr/bin/env bash
# Resolves the tag, makes the folder for the clone in the workspace, and gives yq-facts.sh to the yq steps.
# Env: TAG, EVENT_NAME, REF_NAME, SHA (for an empty TAG), GITHUB_WORKSPACE, GITHUB_OUTPUT.
set -euo pipefail

die() { echo "::error::$*"; exit 1; }

# An empty TAG uses the immutable tag of common/docker-build-push (never latest), so a manifest repository
# always points to the image that this run pushed.
if [ -z "$TAG" ]; then
  # The runner downloads the whole Aegis repository at one ref, so this script is the same version as this action.
  resolve="$(dirname "$0")/../../common/docker-build-push/resolve-tags.sh"
  # The first tag is the immutable one. The second is latest or <branch>-latest.
  if ! tags=$(REGISTRY=registry IMAGE=image bash "$resolve"); then echo "$tags"; exit 1; fi
  first=${tags%%,*}
  TAG=${first#registry/image:}
fi
# A line break in the tag would add other outputs of this step.
[[ "$TAG" != *$'\n'* ]] || die "The tag must be one line."

# The yq container sees only the workspace, so the clone goes there. A new folder for each call lets one job call this action more than once.
folder=$(mktemp -d "$GITHUB_WORKSPACE/.aegis-update-image-tag.XXXXXX")

# The yq container sees only the workspace, not the files of this action. So the yq steps get the script as text.
# folder goes first, so that the cleanup step finds the folder if a later line fails.
{
  echo "folder=${folder#"$GITHUB_WORKSPACE"/}"
  echo "tag=$TAG"
  echo "yq-facts<<AEGIS_YQ_FACTS_END"
  cat "$(dirname "$0")/yq-facts.sh"
  echo "AEGIS_YQ_FACTS_END"
} >> "$GITHUB_OUTPUT"
