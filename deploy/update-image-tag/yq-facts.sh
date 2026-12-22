#!/bin/sh
# Prints the facts about the value at YQ_PATH in FILE of the clone in FOLDER (relative to the workspace), one key=value line each.
# It runs in the container of the mikefarah/yq action, so it is POSIX sh. The inputs come only from the environment,
# so they reach yq as data. It always exits with 0: update-image-tag.sh reads the facts and stops with a clear error.
# Env: FOLDER, FILE, YQ_PATH, TAG.
# printf, not echo, because echo of some sh versions changes backslashes in the value.
# Without the flag, yq does not count the header comment lines, so the line of the value is wrong.
q() { yq --header-preprocess=false "$@"; }
f="$FOLDER/$FILE"
if [ ! -f "$f" ]; then printf '%s\n' "file=missing"; exit 0; fi
printf '%s\n' "file=found"
printf '%s\n' "last_document=$(q 'document_index' "$f" 2> /dev/null | tail -n 1)"
# The type that YAML gives the tag as a plain value: !!str, or for example !!float for 1.10.
printf '%s\n' "plain_tag_type=$(printf 'v: %s\n' "$TAG" | q '.v | tag')"
if ! q -e "$YQ_PATH" "$f" > /dev/null 2>&1; then printf '%s\n' "path=missing"; exit 0; fi
printf '%s\n' "path=found"
count=$(q "[$YQ_PATH] | length" "$f" 2> /dev/null)
printf '%s\n' "count=$count"
[ "$count" = 1 ] || exit 0
for fact in kind tag style line column; do
  printf '%s\n' "$fact=$(q "$YQ_PATH | $fact" "$f")"
done
# The yq action prints its result to the job log, and the runner reads a line that starts with :: as a workflow command.
# So a value with a line break never goes into the result. The tag can only replace a value on one line anyway.
value=$(q "$YQ_PATH" "$f")
cr=$(printf '\r')
case "$value" in
  *"$cr"* | *'
'*) printf '%s\n' "one_line=false" ;;
  *) printf '%s\n' "one_line=true" "value=$value" ;;
esac
