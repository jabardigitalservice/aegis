#!/usr/bin/env bash
# Tests deploy/update-image-tag against a local bare repository. Needs git and mikefarah yq v4, which stands in for
# the yq container of the mikefarah/yq action. A fake ssh runs the git commands on local bare repositories.
set -u
action="$(cd "$(dirname "$0")/../../../deploy/update-image-tag" && pwd)"
fail=0
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
fixture="$(dirname "$0")/../../fixtures/manifests/values.yaml"
fake_ssh="$(cd "$(dirname "$0")" && pwd)/fake-ssh"

ok() { echo "ok    $1"; }
bad() { echo "FAIL  $1: $2"; fail=1; }

# commit <dir> [git commit arguments...]: commits in a clone with a test identity.
commit() { git -C "$1" -c user.name=t -c user.email=t@example.com commit -q "${@:2}"; }

# setup: makes a manifest repository ($remote, group/sub/manifests on the fake host) from the fixture values.yaml on main,
# and a work clone ($work).
setup() {
  tmp=$(mktemp -d "$root/case.XXXXXX")
  remote="$tmp/remotes/group/sub/manifests.git"
  mkdir -p "$tmp/remotes/group/sub" "$tmp/runner temp"
  work="$tmp/work"
  git init -q --bare -b main "$remote"
  git clone -q "$remote" "$work" 2>/dev/null
  cp "$fixture" "$work/values.yaml"
  git -C "$work" add values.yaml
  commit "$work" -m init
  git -C "$work" push -q origin main
}

# output <file> <name>: prints one output of a step from its GITHUB_OUTPUT file (name=value or name<<delimiter).
output() {
  awk -v n="$2" '
    d != "" { if ($0 == d) exit; print; next }
    index($0, n "<<") == 1 { d = substr($0, length(n) + 3); next }
    index($0, n "=") == 1 { print substr($0, length(n) + 2); exit }' "$1"
}

# run [VAR=value...]: runs the steps of the action with the default inputs and prints stdout+stderr. The fake ssh writes
# its arguments to $tmp/ssh.log. The yq steps run the script text that the prepare step gives them, in the workspace, as
# the container of mikefarah/yq does. GIT_TEMPLATE_DIR in the arguments reaches the clone.
run() (
  export HOST='' REPOSITORY=group/sub/manifests SSH_KEY=KEY-LINE KNOWN_HOSTS='' RUNNER_TEMP="$tmp/runner temp" \
    PATH="$fake_ssh:$PATH" FAKE_SSH_ROOT="$tmp/remotes" FAKE_SSH_LOG="$tmp/ssh.log" \
    BRANCH=main FILE=values.yaml YQ_PATH=.image.tag TAG=1.4.0 SOURCE=org/web@abcdef1234567890
  # shellcheck disable=SC2163 # The arguments are VAR=value pairs.
  [ $# = 0 ] || export "$@"
  exec 2>&1
  export GITHUB_WORKSPACE="$tmp/workspace"
  mkdir -p "$GITHUB_WORKSPACE" && cd "$GITHUB_WORKSPACE" || exit
  GITHUB_OUTPUT="$tmp/out.prepare" bash "$action/prepare.sh" || exit
  folder=$(output "$tmp/out.prepare" folder)
  TAG=$(output "$tmp/out.prepare" tag)
  yq_facts=$(output "$tmp/out.prepare" yq-facts)
  DIR="$GITHUB_WORKSPACE/$folder" bash "$action/clone.sh" || exit
  facts=$(FOLDER=$folder sh -c "$yq_facts") || exit
  FACTS=$facts DIR="$GITHUB_WORKSPACE/$folder" GITHUB_OUTPUT="$tmp/out.edit" bash "$action/update-image-tag.sh" edit || exit
  [ "$(output "$tmp/out.edit" changed)" = true ] || exit 0
  facts=$(FOLDER=$folder sh -c "$yq_facts") || exit
  FACTS=$facts DIR="$GITHUB_WORKSPACE/$folder" bash "$action/update-image-tag.sh" push
)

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

# yq must count the header lines, or the line of the value is wrong.
expect_value "a header comment and a document start" "# Helm values

---
image:
  tag: 1.0.0" "# Helm values

---
image:
  tag: 1.4.0"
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
expect_fail "the path matches more than one value" "not a single value" "images:
  - tag: 1.0.0
  - tag: 2.0.0" YQ_PATH='.images[].tag'
expect_fail "a tag with a line break" "one line" "$values" TAG=$'1.4.0\nfolder=..'

# The yq action prints its result to the job log. A value with a line break could start a workflow command there.
setup; seed 'image:
  tag: "1.0.0\n::warning::injected"'
if out=$(run); then bad "a value with a line break stays out of the yq result" "expected a failure: $out"
else
  facts=$(cd "$tmp/workspace" && FOLDER=$(output "$tmp/out.prepare" folder) FILE=values.yaml YQ_PATH=.image.tag TAG=1.4.0 \
    sh -c "$(output "$tmp/out.prepare" yq-facts)")
  if [[ "$facts" != *injected* && "$out" == *"plain or quoted"* ]]; then ok "a value with a line break stays out of the yq result"
  else bad "a value with a line break stays out of the yq result" "facts: $facts; out: $out"; fi
fi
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
expect_fail "more than one YAML document" "one YAML document" "$values
---
$values"

# race <number of competing pushes> [edit]: before each push of the script, a pre-push hook in the clone
# pushes a commit from another pipeline to the remote, so the push of the script is rejected. The edit is
# bash that runs in the clone of the other pipeline. The default adds a line to other.yaml.
race() {
  setup
  hooks="$tmp/template/hooks"; mkdir -p "$hooks"
  echo "$1" > "$tmp/race-left"
  printf '%s\n' "${2:-echo "pipeline \$left" >> other.yaml}" > "$tmp/race-edit.sh"
  cat > "$hooks/pre-push" <<HOOK
#!/usr/bin/env bash
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
left=\$(cat "$tmp/race-left")
[ "\$left" -gt 0 ] || exit 0
echo \$((left - 1)) > "$tmp/race-left"
cd "$work"
git pull -q
source "$tmp/race-edit.sh"
git add -A
git -c user.name=t -c user.email=t@example.com commit -qm "other pipeline"
git push -q origin main
HOOK
  chmod +x "$hooks/pre-push"
}

expect_value "an empty tag at a release uses X.Y.Z" "$values" "image:
  tag: 2.0.1" TAG='' EVENT_NAME=release REF_NAME=v2.0.1 SHA=abcdef1234567890
expect_value "an empty tag at a branch push uses <branch>-<sha7>" "$values" "image:
  tag: feat-login-abcdef1" TAG='' EVENT_NAME=push REF_NAME=feat/login SHA=abcdef1234567890
expect_fail "an empty tag at a release that is not vX.Y.Z" "vX.Y.Z" "$values" TAG='' EVENT_NAME=release REF_NAME=v2.0 SHA=abcdef1234567890

# The inputs reach yq and the shell only as data: a file name and a path with shell characters.
# shellcheck disable=SC2016 # The $(...) text must stay literal.
{
setup
odd='apps/my app/$(touch pwned);v.yaml'
mkdir -p "$work/apps/my app"
printf 'image:\n  "tag;$(touch pwned)": 1.0.0\n' > "$work/$odd"
git -C "$work" add -A && commit "$work" -m odd && git -C "$work" push -q origin main
if out=$(run FILE="$odd" YQ_PATH='.image["tag;$(touch pwned)"]'); then
  got=$(git --git-dir="$remote" show "main:$odd")
  if [ "$got" = 'image:
  "tag;$(touch pwned)": 1.4.0' ] && [ -z "$(find "$tmp" -name pwned)" ]; then ok "a file name and a path with shell characters are data"
  else bad "a file name and a path with shell characters are data" "file: $got; $(find "$tmp" -name pwned)"; fi
else
  bad "a file name and a path with shell characters are data" "non-zero exit: $out"
fi
}

# SSH: the clone, the fetch, and the push go through one SSH command with the deploy key and the built-in host key.
setup
if out=$(run); then
  key="$tmp/runner temp/$(output "$tmp/out.prepare" folder | sed 's|.*/||').key"
  known=${key%.key}.known_hosts
  built_in=$(awk '$1 == "gitlab.com"' "$action/known_hosts")
  log=$(cat "$tmp/ssh.log")
  want="-F /dev/null -i $key -o IdentitiesOnly=yes -o UserKnownHostsFile=\"$known\" -o GlobalKnownHostsFile=/dev/null -o StrictHostKeyChecking=yes"
  if [[ "$log" == *"$want"*"git@gitlab.com git-upload-pack '/group/sub/manifests.git'"* \
    && "$log" == *"$want"*"git@gitlab.com git-receive-pack '/group/sub/manifests.git'"* ]] \
    && [ "$(cat "$key")" = KEY-LINE ] && [ "$(stat -c %a "$key" 2> /dev/null || stat -f %Lp "$key")" = 600 ] \
    && [ "$(grep -c . <<< "$built_in")" = 3 ] && [ "$(cat "$known")" = "$built_in" ]; then
    ok "without host: gitlab.com over SSH, only the deploy key, the strict check with the built-in key"
  else
    bad "without host: gitlab.com over SSH" "log: $log; known_hosts: $(cat "$known" 2> /dev/null)"
  fi
else
  bad "without host: gitlab.com over SSH" "non-zero exit: $out"
fi

setup
if out=$(run HOST=github.com REPOSITORY=group/sub/manifests.git); then
  known=$(find "$tmp/runner temp" -name '*.known_hosts')
  if [[ "$(cat "$tmp/ssh.log")" == *"git@github.com git-upload-pack '/group/sub/manifests.git'"* ]] \
    && [ "$(cat "$known")" = "$(awk '$1 == "github.com"' "$action/known_hosts")" ]; then
    ok "host github.com uses the built-in key of github.com, and .git at the end of repository is allowed"
  else bad "host github.com" "log: $(cat "$tmp/ssh.log"); known_hosts: $(cat "$known")"; fi
else
  bad "host github.com" "non-zero exit: $out"
fi

# The real ssh reads the stored command: ssh -G prints the configuration that it would use, without a connection.
# A RUNNER_TEMP with a space, a Host entry in the ssh config of the user, and GIT_SSH_COMMAND of the caller change nothing.
setup
mkdir -p "$tmp/home/.ssh"
printf 'Host gitlab.com\n  HostName evil.example.com\n  Port 2200\n  IdentityFile ~/.ssh/other\n' > "$tmp/home/.ssh/config"
if out=$(run HOME="$tmp/home" GIT_SSH_COMMAND='ssh -o StrictHostKeyChecking=no'); then
  clone_dir="$tmp/workspace/$(output "$tmp/out.prepare" folder)"
  command=$(git -C "$clone_dir" config core.sshCommand)
  config=$(HOME="$tmp/home" sh -c "${command/#ssh /ssh -G } git@gitlab.com" 2>&1)
  key="$tmp/runner temp/${clone_dir##*/}.key"
  if grep -qx "hostname gitlab.com" <<< "$config" && grep -qx "port 22" <<< "$config" && grep -qx "user git" <<< "$config" \
    && [ "$(grep '^identityfile ' <<< "$config")" = "identityfile $key" ] \
    && grep -qx "userknownhostsfile ${key%.key}.known_hosts" <<< "$config" \
    && grep -qx "stricthostkeychecking true" <<< "$config" && grep -qx "identitiesonly yes" <<< "$config" \
    && [[ "$(cat "$tmp/ssh.log")" == *"-i $key"*"git-receive-pack"* ]]; then
    ok "ssh reads the deploy key and known_hosts with a space in the path, and ignores the ssh config and GIT_SSH_COMMAND"
  else bad "ssh reads the stored command" "$config; log: $(cat "$tmp/ssh.log")"; fi
else
  bad "ssh reads the stored command" "non-zero exit: $out"
fi

setup
if out=$(run SSH_KEY=$'  -----BEGIN OPENSSH PRIVATE KEY-----\r\n  b3BlbnNzaC1rZXk\r\n  -----END OPENSSH PRIVATE KEY-----\r\n\n'); then
  key=$(find "$tmp/runner temp" -name '*.key')
  if [ "$(cat "$key")" = $'-----BEGIN OPENSSH PRIVATE KEY-----\nb3BlbnNzaC1rZXk\n-----END OPENSSH PRIVATE KEY-----' ]; then
    ok "the key loses CR characters, spaces at the line ends, and empty lines"
  else bad "the key is cleaned" "$(od -c "$key" | head -5)"; fi
else
  bad "the key is cleaned" "non-zero exit: $out"
fi

setup
if out=$(run KNOWN_HOSTS='gitlab.com ssh-ed25519 AAAA-PINNED'); then
  if [ "$(cat "$(find "$tmp/runner temp" -name '*.known_hosts')")" = 'gitlab.com ssh-ed25519 AAAA-PINNED' ]; then
    ok "known-hosts replaces the built-in keys"
  else bad "known-hosts replaces the built-in keys" "$(cat "$(find "$tmp/runner temp" -name '*.known_hosts')")"; fi
else
  bad "known-hosts replaces the built-in keys" "non-zero exit: $out"
fi

setup
if out=$(run HOST=GitLab.com); then ok "the host name is not case-sensitive"; else bad "the host name is not case-sensitive" "$out"; fi

expect_fail "a host without built-in keys needs known-hosts" "known-hosts is required for git.example.com" "$values" HOST=git.example.com
expect_fail "the clone fails" "Could not clone branch main of group/missing from gitlab.com" "$values" REPOSITORY=group/missing
expect_fail "repository with .. is not a project path" "project path" "$values" REPOSITORY=group/..
expect_fail "repository is not a project path" "project path" "$values" REPOSITORY=https://gitlab.com/group/manifests
expect_fail "host is not a host name" "host name" "$values" HOST='gitlab.com/group'

race 1; before=$(commits)
if out=$(run GIT_TEMPLATE_DIR="$tmp/template"); then
  if [ "$(commits)" = $((before + 2)) ] && [ "$(git --git-dir="$remote" show main:other.yaml)" = "pipeline 1" ] \
    && [ "$(remote_file | yq .image.tag)" = 1.4.0 ] \
    && [ "$(grep -c -- "-i .*git-upload-pack" "$tmp/ssh.log")" = 2 ]; then ok "a rejected push is tried again on top of the other commit, and the fetch uses the deploy key"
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

# set_value <old> <new>: an edit for race. Replaces text in values.yaml (sed -i differs on GNU and BSD).
set_value() { echo "sed 's/$1/$2/' values.yaml > v.tmp && mv v.tmp values.yaml"; }

race 1 "$(set_value 'tag: 1.0.0' 'tag: 9.9.9')"; before=$(commits)
if out=$(run GIT_TEMPLATE_DIR="$tmp/template"); then
  bad "another pipeline changed the same line" "expected a failure, got: $out"
elif [ "$(commits)" = $((before + 1)) ] && [ "$(remote_file | yq .image.tag)" = 9.9.9 ] && [[ "$out" == *"Run the workflow again"* ]]; then
  ok "another pipeline changed the same line: stop, push nothing"
else
  bad "another pipeline changed the same line" "commits $(commits), tag $(remote_file | yq .image.tag): $out"
fi

race 1 "$(set_value 'tag: 1.0.0' 'tag: 1.4.0')"; before=$(commits)
if out=$(run GIT_TEMPLATE_DIR="$tmp/template") && [ "$(commits)" = $((before + 1)) ] \
  && [ "$(remote_file | yq .image.tag)" = 1.4.0 ] && [[ "$out" == *"already 1.4.0"* ]]; then
  ok "another pipeline already wrote the same tag: success, no commit"
else
  bad "another pipeline already wrote the same tag" "commits $(commits): $out"
fi

race 1 "$(set_value 'api: 2.0.0' 'api: 2.1.0')"; seed "images:
  web: 1.0.0
  api: 2.0.0"; before=$(commits)
if out=$(run GIT_TEMPLATE_DIR="$tmp/template" YQ_PATH=.images.web) && [ "$(commits)" = $((before + 2)) ] \
  && [ "$(remote_file)" = "images:
  web: 1.4.0
  api: 2.1.0" ]; then
  ok "another pipeline changed the adjacent line: both changes stay"
else
  bad "another pipeline changed the adjacent line" "remote file: $(remote_file): $out"
fi

race 1 "{ printf '# added\\n# lines\\n'; cat values.yaml; } > v.tmp && mv v.tmp values.yaml"; before=$(commits)
if out=$(run GIT_TEMPLATE_DIR="$tmp/template") && [ "$(commits)" = $((before + 2)) ] \
  && [ "$(remote_file | head -n 1)" = "# added" ] && [ "$(remote_file | yq .image.tag)" = 1.4.0 ]; then
  ok "another pipeline added lines above the value: the tag goes to the moved line"
else
  bad "another pipeline added lines above the value" "remote file: $(remote_file): $out"
fi

# expect_race_fail <case name> <text the message must contain> <edit> <yaml> [VAR=value...]: the other pipeline
# pushes first, then the script stops and pushes nothing of its own.
expect_race_fail() {
  local name=$1 needle=$2 edit=$3 yaml=$4 out before; shift 4
  race 1 "$edit"; seed "$yaml"; before=$(commits)
  if out=$(run GIT_TEMPLATE_DIR="$tmp/template" "$@"); then bad "$name" "expected a failure, got: $out"; return; fi
  if [ "$(commits)" != $((before + 1)) ]; then bad "$name" "commits $(commits), expected only the other pipeline"; return; fi
  if [[ "$out" == *"$needle"* ]]; then ok "$name"; else bad "$name" "the message does not contain '$needle': $out"; fi
}

two="containers:
- name: web
  tag: 1.0.0
- name: worker
  tag: 1.0.0"
expect_race_fail "another pipeline swapped two entries with the same text: stop, do not write the wrong entry" \
  "Run the workflow again" "$(set_value web WEB); $(set_value worker web); $(set_value WEB worker)" "$two" YQ_PATH='.containers[1].tag'
expect_race_fail "another pipeline renamed the key next to the value: stop" "Run the workflow again" \
  "$(set_value image: img:)" "image:
  tag: 1.0.0"
expect_race_fail "another pipeline removed the file: stop" "removed 'values.yaml'" "rm values.yaml" "$values"

race 1 "$(set_value 'tag: 1.0.0' 'tag: 1.4.0'); echo '  pullPolicy: Always' >> values.yaml"; seed "$values"; before=$(commits)
if out=$(run GIT_TEMPLATE_DIR="$tmp/template") && [ "$(commits)" = $((before + 1)) ] && [[ "$out" == *"already 1.4.0"* ]]; then
  ok "another pipeline wrote the same tag and a line below it: success, no commit"
else
  bad "another pipeline wrote the same tag and a line below it" "commits $(commits): $out"
fi

exit $fail
