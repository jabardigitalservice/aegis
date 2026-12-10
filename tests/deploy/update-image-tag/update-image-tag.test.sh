#!/usr/bin/env bash
# Tests deploy/update-image-tag against a local bare repository. Needs git and mikefarah yq v4.
set -u
script="$(cd "$(dirname "$0")/../../../deploy/update-image-tag" && pwd)/update-image-tag.sh"
fail=0
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
fixture="$(dirname "$0")/../../fixtures/manifests/values.yaml"

ok() { echo "ok    $1"; }
bad() { echo "FAIL  $1: $2"; fail=1; }

# commit <dir> [git commit arguments...]: commits in a clone with a test identity.
commit() { git -C "$1" -c user.name=t -c user.email=t@example.com commit -q "${@:2}"; }

# setup: makes a manifest repository ($remote) from the fixture values.yaml on main, and a work clone ($work).
setup() {
  tmp=$(mktemp -d "$root/case.XXXXXX")
  remote="$tmp/remote.git"
  work="$tmp/work"
  git init -q --bare -b main "$remote"
  git clone -q "$remote" "$work" 2>/dev/null
  cp "$fixture" "$work/values.yaml"
  git -C "$work" add values.yaml
  commit "$work" -m init
  git -C "$work" push -q origin main
}

# run [VAR=value...]: runs the script with the default inputs, and prints stdout+stderr.
run() {
  env REPOSITORY="file://$remote" BRANCH=main FILE=values.yaml YQ_PATH=.image.tag TAG=1.4.0 \
    SOURCE=org/web@abcdef1234567890 SSH_KEY='' KNOWN_HOSTS='' "$@" bash "$script" 2>&1
}

# seed <yaml>: commits values.yaml with this content to main of the remote.
seed() {
  printf '%s\n' "$1" > "$work/values.yaml"
  commit "$work" -am seed
  git -C "$work" push -q origin main
}

# expect_value <case name> <yaml before> <yaml after> [VAR=value...]
expect_value() {
  local name=$1 before=$2 after=$3 out; shift 3
  setup; seed "$before"
  if ! out=$(run "$@"); then bad "$name" "non-zero exit: $out"; return; fi
  if [ "$(remote_file)" = "$after" ]; then ok "$name"; else bad "$name" "remote file: $(remote_file)"; fi
}

# expect_fail <case name> <text the message must contain> <yaml> [VAR=value...]: the script fails and makes no commit.
expect_fail() {
  local name=$1 needle=$2 yaml=$3 out before; shift 3
  setup; seed "$yaml"; before=$(commits)
  if out=$(run "$@"); then bad "$name" "expected a failure, got: $out"; return; fi
  if [ "$(commits)" != "$before" ]; then bad "$name" "a commit was pushed"; return; fi
  if [[ "$out" == *"$needle"* ]]; then ok "$name"; else bad "$name" "the message does not contain '$needle': $out"; fi
}

# remote_file: prints values.yaml on main of the remote.
remote_file() { git --git-dir="$remote" show main:values.yaml; }
commits() { git --git-dir="$remote" rev-list --count main; }

setup
if out=$(run); then
  want=$(sed 's/tag: 1.0.0/tag: 1.4.0/' "$work/values.yaml")
  if [ "$(remote_file)" = "$want" ]; then ok "the path gets the tag, the rest of the file stays the same"
  else bad "the path gets the tag" "remote file: $(remote_file)"; fi
  msg=$(git --git-dir="$remote" log -1 --format='%an <%ae>%n%B' main)
  case "$msg" in
    "github-actions[bot] <41898282+github-actions[bot]@users.noreply.github.com>
chore: update image tag to 1.4.0 in values.yaml

Source: org/web@abcdef1234567890"*) ok "author and message" ;;
    *) bad "author and message" "$msg" ;;
  esac
else
  bad "the path gets the tag" "non-zero exit: $out"
fi

expect_value "double quotes stay" 'image: {tag: "1.0.0"}  # pinned' 'image: {tag: "1.4.0"}  # pinned'
expect_value "single quotes stay" "image:
  tag: '1.0.0'" "image:
  tag: '1.4.0'"
expect_value "a plain tag that YAML reads as a number gets quotes" "image:
  tag: 1.0.0" 'image:
  tag: "1.10"' TAG=1.10
expect_value "the path is in an indentless sequence" "containers:
- name: web
  tag: 1.0.0
- name: worker
  tag: 1.0.0" "containers:
- name: web
  tag: 1.0.0
- name: worker
  tag: 1.4.0" YQ_PATH='.containers[1].tag'

setup; before=$(commits)
if out=$(run TAG=1.0.0) && [ "$(commits)" = "$before" ] && [[ "$out" == *"already 1.0.0"* ]]; then
  ok "the value is already the tag: no commit, success"
else
  bad "the value is already the tag" "exit or commits wrong: $out"
fi

values="image:
  tag: 1.0.0"
expect_fail "the file does not exist" "nope.yaml" "$values" FILE=nope.yaml
expect_fail "the path does not exist" ".imgae.tag" "$values" YQ_PATH=.imgae.tag
expect_fail "the path is not a single value" "not a single value" "$values" YQ_PATH=.image
expect_fail "a block scalar is not supported" "block scalar" "image:
  tag: |
    1.0.0"
expect_value "a number that equals the tag gets quotes" "image:
  tag: 1.0" 'image:
  tag: "1.0"' TAG=1.0
expect_value "a backslash in the tag stays as it is" "$values" 'image:
  tag: a\b' TAG='a\b'
expect_fail "the value is empty" "empty" "image:
  tag:"
expect_fail "an anchor at the value" "plain or quoted" "image:
  tag: &t 1.0.0"
expect_fail "an escape in the value" "plain or quoted" 'image:
  tag: "1.0\u002e0"'
expect_fail "an alias at the path" "alias" "base: &b 1.0.0
image:
  tag: *b"
expect_fail "no ssh-key for an SSH URL" "ssh-key is required" "$values" REPOSITORY=git@example.test:org/manifests.git
expect_fail "more than one YAML document" "one YAML document" "$values
---
$values"

# race <number of competing pushes>: before each push of the script, a pre-push hook in the clone pushes
# a commit from another pipeline to the remote, so the push of the script is rejected.
race() {
  setup
  hooks="$tmp/template/hooks"; mkdir -p "$hooks"
  echo "$1" > "$tmp/race-left"
  cat > "$hooks/pre-push" <<HOOK
#!/usr/bin/env bash
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
left=\$(cat "$tmp/race-left")
[ "\$left" -gt 0 ] || exit 0
echo \$((left - 1)) > "$tmp/race-left"
git -C "$work" pull -q
echo "pipeline \$left" >> "$work/other.yaml"
git -C "$work" add other.yaml
git -C "$work" -c user.name=t -c user.email=t@example.com commit -qm "other pipeline"
git -C "$work" push -q origin main
HOOK
  chmod +x "$hooks/pre-push"
}

expect_value "an empty tag at a release uses X.Y.Z" "$values" "image:
  tag: 2.0.1" TAG='' EVENT_NAME=release REF_NAME=v2.0.1 SHA=abcdef1234567890
expect_value "an empty tag at a branch push uses <branch>-<sha7>" "$values" "image:
  tag: feat-login-abcdef1" TAG='' EVENT_NAME=push REF_NAME=feat/login SHA=abcdef1234567890
expect_fail "an empty tag at a release that is not vX.Y.Z" "vX.Y.Z" "$values" TAG='' EVENT_NAME=release REF_NAME=v2.0 SHA=abcdef1234567890

fake="$root/fake-yq"; mkdir "$fake"
printf '#!/bin/sh\necho "yq 3.4.3"\n' > "$fake/yq"; chmod +x "$fake/yq"
expect_fail "a yq that is not mikefarah v4" "mikefarah yq v4" "$values" PATH="$fake:$PATH"

# SSH: a fake ssh-keyscan and a fake ssh record their arguments. The fake ssh also copies the key and
# known_hosts it gets, then fails, so the clone stops there.
fake_ssh() {
  setup
  bin="$tmp/bin"; mkdir -p "$bin"
  cat > "$bin/ssh-keyscan" <<FAKE
#!/usr/bin/env bash
echo "\$*" > "$tmp/keyscan-args"
echo "example.test ssh-ed25519 SCANNEDKEY"
FAKE
  cat > "$bin/ssh" <<FAKE
#!/usr/bin/env bash
echo "\$*" > "$tmp/ssh-args"
while [ \$# -gt 0 ]; do
  case "\$1" in
    -i) cp "\$2" "$tmp/ssh-key"; shift ;;
    -o) case "\$2" in UserKnownHostsFile=*) cp "\${2#UserKnownHostsFile=}" "$tmp/ssh-known-hosts" ;; esac; shift ;;
  esac
  shift
done
exit 1
FAKE
  chmod +x "$bin/ssh-keyscan" "$bin/ssh"
}

fake_ssh
out=$(run PATH="$bin:$PATH" REPOSITORY=ssh://git@example.test:2222/org/manifests.git SSH_KEY='KEY-LINE-1
KEY-LINE-2')
if [ "$(cat "$tmp/keyscan-args" 2> /dev/null)" = "-p 2222 example.test" ] && [[ "$out" == *"::warning::"*"ssh-keyscan"* ]] \
  && [ "$(cat "$tmp/ssh-known-hosts")" = "example.test ssh-ed25519 SCANNEDKEY" ] \
  && [ "$(cat "$tmp/ssh-key")" = "KEY-LINE-1
KEY-LINE-2" ] && [ "$(tail -c 1 "$tmp/ssh-key" | od -An -c | tr -d ' ')" = '\n' ] \
  && [[ "$(cat "$tmp/ssh-args")" == *"StrictHostKeyChecking=yes"* ]]; then
  ok "ssh:// URL with a port and no known-hosts: ssh-keyscan with a warning, key ends with a newline"
else
  bad "ssh:// URL without known-hosts" "keyscan '$(cat "$tmp/keyscan-args" 2> /dev/null)', ssh '$(cat "$tmp/ssh-args" 2> /dev/null)': $out"
fi

fake_ssh
out=$(run PATH="$bin:$PATH" REPOSITORY=git@example.test:org/manifests.git SSH_KEY=KEY KNOWN_HOSTS='example.test ssh-ed25519 PINNED')
if [ ! -e "$tmp/keyscan-args" ] && [[ "$out" != *"::warning::"* ]] \
  && [ "$(cat "$tmp/ssh-known-hosts" 2> /dev/null)" = "example.test ssh-ed25519 PINNED" ]; then
  ok "scp-like URL with known-hosts: no ssh-keyscan, the pinned key is used"
else
  bad "scp-like URL with known-hosts" "ssh '$(cat "$tmp/ssh-args" 2> /dev/null)': $out"
fi

race 1; before=$(commits)
if out=$(run GIT_TEMPLATE_DIR="$tmp/template"); then
  if [ "$(commits)" = $((before + 2)) ] && [ "$(git --git-dir="$remote" show main:other.yaml)" = "pipeline 1" ] \
    && [ "$(remote_file | yq .image.tag)" = 1.4.0 ]; then ok "a rejected push is tried again on top of the other commit"
  else bad "a rejected push is tried again" "commits $(commits), other.yaml or tag wrong"; fi
else
  bad "a rejected push is tried again" "non-zero exit: $out"
fi

race 3; before=$(commits)
if out=$(run GIT_TEMPLATE_DIR="$tmp/template"); then
  bad "3 rejected pushes stop the action" "expected a failure, got: $out"
elif [ "$(commits)" = $((before + 3)) ] && [[ "$out" == *"after 3 attempts"* ]]; then
  ok "3 rejected pushes stop the action"
else
  bad "3 rejected pushes stop the action" "commits $(commits), message: $out"
fi

exit $fail
