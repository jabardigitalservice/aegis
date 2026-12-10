#!/usr/bin/env bash
# Sets one yq path in one YAML file of the manifest repository to the image tag, then commits and pushes.
# update-image-tag.sh edit: checks the facts of yq-facts.sh and writes the tag. Sets the output changed.
# update-image-tag.sh push: checks the facts after the edit, then commits and pushes.
# Env: DIR (a clone of the manifest repository from clone.sh, with the SSH command for the push), BRANCH, FILE, YQ_PATH,
# TAG, FACTS (the output of yq-facts.sh), GITHUB_OUTPUT (edit), SOURCE (push: repository@sha for the commit message).
set -euo pipefail

die() { echo "::error::$*"; exit 1; }

# fact <name>: prints one fact of FACTS. Each fact is one line, and the first line with the name is the fact.
fact() { sed -n "s/^$1=//p" <<< "$FACTS" | head -n 1; }

# check_path: stops if FILE or YQ_PATH cannot take the tag.
check_path() {
  [ "$(fact file)" = found ] || die "The file '$FILE' does not exist on branch $BRANCH of the manifest repository."
  [ "$(fact last_document)" = 0 ] || die "'$FILE' must contain one YAML document only."
  [ "$(fact path)" = found ] || die "The path '$YQ_PATH' does not exist in '$FILE', or its value is empty."
  [ "$(fact count)" = 1 ] || die "The path '$YQ_PATH' in '$FILE' is not a single value."
  [ "$(fact kind)" != alias ] || die "The value at '$YQ_PATH' in '$FILE' is an alias (*name). Write the tag at the path itself."
  case "$(fact tag)" in
    '!!str' | '!!int' | '!!float') ;;
    *) die "The path '$YQ_PATH' in '$FILE' is not a single value." ;;
  esac
  case "$(fact style)" in
    literal | folded) die "The value at '$YQ_PATH' in '$FILE' is a block scalar (| or >). Write the tag on one line." ;;
  esac
  [ "$(fact one_line)" = true ] \
    || die "The value at '$YQ_PATH' in '$FILE' must be a plain or quoted value without an anchor, a type tag, or an escape."
}

# lines_above: prints the lines of FILE before line. BSD head rejects -n 0, so awk is used.
lines_above() { N=$line awk 'NR < ENVIRON["N"]' "$FILE"; }

# set_tag: replaces only the value text at YQ_PATH. yq -i rewrites the whole file (blank lines, indentation), so it is not used.
set_tag() {
  local line col old new
  line=$(fact line)
  col=$(fact column)
  old=$(fact value)
  case "$(fact style)" in
    double) old="\"$old\"" new="\"$TAG\"" ;;
    single) old="'$old'" new="'$TAG'" ;;
    *)
      # A plain 1.10 or 2024 is a number in YAML. Quotes keep the tag a string.
      if [ "$(fact plain_tag_type)" = '!!str' ]; then new=$TAG; else new="\"$TAG\""; fi
      ;;
  esac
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

# edit: writes the tag, or stops with success if the value is already the tag.
edit() {
  check_path
  # A number that looks like the tag (tag: 1.0) still gets quotes.
  if [ "$(fact value)" = "$TAG" ] && [ "$(fact tag)" = '!!str' ]; then
    echo "changed=false" >> "$GITHUB_OUTPUT"
    already_done
  fi
  set_tag
  echo "changed=true" >> "$GITHUB_OUTPUT"
}

# push: commits the edit and pushes it. Another pipeline can push to the same branch between the clone and the push.
# Then the push is rejected, and the commit goes on top of the latest branch.
push() {
  [ "$(fact one_line)" = true ] && [ "$(fact value)" = "$TAG" ] || die "The tag could not be written at '$YQ_PATH' in '$FILE'."
  # For the retry: the line of the value, the lines above it, and the line before and after the edit.
  line=$(fact line)
  above=$(lines_above)
  old_line=$(git show "HEAD:./$FILE" | sed -n "${line}p")
  new_line=$(sed -n "${line}p" "$FILE")
  commit_tag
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
}

# A GIT_SSH_COMMAND or GIT_SSH of the caller replaces the SSH command of the clone, and with it the deploy key.
unset GIT_SSH_COMMAND GIT_SSH
cd "$DIR"
case "${1:-}" in
  edit) edit ;;
  push) push ;;
  *) die "Usage: update-image-tag.sh edit|push" ;;
esac
