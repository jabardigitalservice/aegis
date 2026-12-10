#!/usr/bin/env bash
# Sets one yq path in one YAML file of the manifest repository to the image tag, then commits and pushes.
# Env: REPOSITORY, SSH_KEY, KNOWN_HOSTS, BRANCH, FILE, YQ_PATH, TAG, SOURCE (repository@sha for the commit message).
# An empty TAG also needs EVENT_NAME, REF_NAME, and SHA.
set -euo pipefail

die() { echo "::error::$*"; exit 1; }

yq --version 2> /dev/null | grep -q 'mikefarah.* v4\.' || die "This action needs mikefarah yq v4 on the runner (https://github.com/mikefarah/yq)."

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

work=$(mktemp -d)
ssh_dir=$(mktemp -d)
trap 'rm -rf "$work" "$ssh_dir"' EXIT

# SSH_KEY is the deploy key. KNOWN_HOSTS is the host key of the git server.
if [ -z "${SSH_KEY:-}" ]; then
  # Only a local file:// repository (the CI test) works without a deploy key.
  case "$REPOSITORY" in
    file://*) ;;
    *) die "ssh-key is required for $REPOSITORY." ;;
  esac
else
  # A secret often loses its last newline. Without it, ssh rejects the key ("invalid format").
  printf '%s\n' "$SSH_KEY" > "$ssh_dir/key"
  chmod 600 "$ssh_dir/key"
  if [ -n "${KNOWN_HOSTS:-}" ]; then
    printf '%s\n' "$KNOWN_HOSTS" > "$ssh_dir/known_hosts"
  else
    # ssh://[user@]host[:port]/path or [user@]host:path
    case "$REPOSITORY" in
      ssh://*) hostport=${REPOSITORY#ssh://}; hostport=${hostport%%/*}; hostport=${hostport#*@} ;;
      *) hostport=${REPOSITORY%%:*}; hostport=${hostport#*@} ;;
    esac
    host=${hostport%%:*}
    port=${hostport#"$host"}; port=${port#:}
    echo "::warning::known-hosts is empty, so the host key of $host comes from ssh-keyscan. The action cannot detect a false host. Set known-hosts to pin the key."
    ssh-keyscan -p "${port:-22}" "$host" > "$ssh_dir/known_hosts" 2> /dev/null || true
    [ -s "$ssh_dir/known_hosts" ] || die "ssh-keyscan got no host key from $host."
  fi
  export GIT_SSH_COMMAND="ssh -i '$ssh_dir/key' -o IdentitiesOnly=yes -o UserKnownHostsFile='$ssh_dir/known_hosts' -o StrictHostKeyChecking=yes"
fi

# check_path: stops if FILE or YQ_PATH cannot take the tag.
check_path() {
  [ -f "$FILE" ] || die "The file '$FILE' does not exist on branch $BRANCH of the manifest repository."
  [ "$(yq 'document_index' "$FILE" | tail -n 1)" = 0 ] || die "'$FILE' must contain one YAML document only."
  yq -e "$YQ_PATH" "$FILE" > /dev/null 2>&1 || die "The path '$YQ_PATH' does not exist in '$FILE', or its value is empty."
  [ "$(yq "$YQ_PATH | kind" "$FILE")" != alias ] || die "The value at '$YQ_PATH' in '$FILE' is an alias (*name). Write the tag at the path itself."
  case "$(yq "$YQ_PATH | tag" "$FILE")" in
    '!!str' | '!!int' | '!!float') ;;
    *) die "The path '$YQ_PATH' in '$FILE' is not a single value." ;;
  esac
  case "$(yq "$YQ_PATH | style" "$FILE")" in
    literal | folded) die "The value at '$YQ_PATH' in '$FILE' is a block scalar (| or >). Write the tag on one line." ;;
  esac
}

# lines_above: prints the lines of FILE before line. BSD head rejects -n 0, so awk is used.
lines_above() { N=$line awk 'NR < ENVIRON["N"]' "$FILE"; }

# set_tag: replaces only the value text at YQ_PATH. yq -i rewrites the whole file (blank lines, indentation), so it is not used.
# Sets line, above (the lines before it), old_line, and new_line for the retry.
set_tag() {
  local col style old new
  line=$(yq "$YQ_PATH | line" "$FILE")
  col=$(yq "$YQ_PATH | column" "$FILE")
  style=$(yq "$YQ_PATH | style" "$FILE")
  old=$(yq "$YQ_PATH" "$FILE")
  case "$style" in
    double) old="\"$old\"" new="\"$TAG\"" ;;
    single) old="'$old'" new="'$TAG'" ;;
    *)
      # A plain 1.10 or 2024 is a number in YAML. Quotes keep the tag a string.
      if [ "$(printf 'v: %s\n' "$TAG" | yq '.v | tag')" = '!!str' ]; then new=$TAG; else new="\"$TAG\""; fi
      ;;
  esac
  above=$(lines_above)
  old_line=$(sed -n "${line}p" "$FILE")
  # ENVIRON, not awk -v, because -v changes backslashes. Exit 3: the text at the column is not the value (anchor, type tag, escape,
  # or a character that is not ASCII before the value on the line).
  N=$line C=$col OLD=$old NEW=$new awk '
    NR == ENVIRON["N"] {
      c = ENVIRON["C"]; old = ENVIRON["OLD"]
      if (substr($0, c, length(old)) != old) exit 3
      $0 = substr($0, 1, c - 1) ENVIRON["NEW"] substr($0, c + length(old))
    }
    { print }' "$FILE" > "$FILE.tmp" \
    || die "The value at '$YQ_PATH' in '$FILE' must be a plain or quoted value without an anchor, a type tag, or an escape."
  mv "$FILE.tmp" "$FILE"
  new_line=$(sed -n "${line}p" "$FILE")
  [ "$(yq "$YQ_PATH" "$FILE")" = "$TAG" ] || die "The tag could not be written at '$YQ_PATH' in '$FILE'."
}

# bot: runs git as github-actions[bot].
bot() { git -c user.name='github-actions[bot]' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' "$@"; }

# commit_tag: commits FILE with the message of this action.
commit_tag() {
  git add "$FILE"
  bot commit -q -m "chore: update image tag to $TAG in $FILE" -m "Source: $SOURCE"
}

# already_done: the value is already TAG. Stops with success.
already_done() {
  echo "The value at '$YQ_PATH' in '$FILE' is already $TAG. Nothing to commit."
  exit 0
}

# write_line_again: after a rebase conflict, writes new_line again on the latest branch. Only the lines above a value
# set its yq path, so it writes only if those lines did not change. Git also stops on a change on an adjacent line.
write_line_again() {
  git reset -q --hard FETCH_HEAD
  [ -f "$FILE" ] || die "Another commit on $BRANCH removed '$FILE'."
  if [ "$(lines_above)" = "$above" ]; then
    case "$(sed -n "${line}p" "$FILE")" in
      "$new_line") already_done ;;
      "$old_line")
        N=$line NEW=$new_line awk 'NR == ENVIRON["N"] { $0 = ENVIRON["NEW"] } { print }' "$FILE" > "$FILE.tmp"
        mv "$FILE.tmp" "$FILE"
        commit_tag
        return
        ;;
    esac
  fi
  die "Another commit on $BRANCH changed the line of the value or the lines above it in '$FILE'. Run the workflow again to write $TAG."
}

# rebase_on_latest: puts the commit of this run on top of the latest branch. yq is not used here, so the edit does not run again.
rebase_on_latest() {
  git fetch -q origin "$BRANCH" || die "Could not get the latest $BRANCH of the manifest repository."
  if bot rebase -q FETCH_HEAD > /dev/null 2>&1; then
    # The rebase drops the commit if the other commit made the same change.
    [ "$(git rev-parse HEAD)" != "$(git rev-parse FETCH_HEAD)" ] || already_done
    return
  fi
  bot rebase --abort 2> /dev/null || true
  write_line_again
}

git clone -q --depth 1 --branch "$BRANCH" "$REPOSITORY" "$work"
cd "$work"

check_path
# A number that looks like the tag (tag: 1.0) still gets quotes.
if [ "$(yq "$YQ_PATH" "$FILE")" = "$TAG" ] && [ "$(yq "$YQ_PATH | tag" "$FILE")" = '!!str' ]; then already_done; fi
set_tag
commit_tag

# Another pipeline can push to the same branch between the clone and the push. Then the push is rejected.
for attempt in 1 2 3; do
  if git push -q origin "HEAD:$BRANCH"; then
    echo "Pushed: $YQ_PATH in $FILE is $TAG."
    exit 0
  fi
  [ "$attempt" = 3 ] && break
  echo "The push was rejected (attempt $attempt of 3). Getting the latest $BRANCH again."
  rebase_on_latest
done
die "The push to $BRANCH was rejected after 3 attempts."
