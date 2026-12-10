#!/usr/bin/env bash
# Tests the JSA deploy notification of common/telegram-notify.
set -u
script="$(dirname "$0")/../../../common/telegram-notify/build-message.sh"
fail=0

# expect <case name> <HTML that Telegram receives> <VAR=value...>: runs the script with the base env plus overrides.
# The script output goes through html.unescape first, as drone-telegram (behind appleboy/telegram-action) does before it sends.
expect() {
  local name=$1 want=$2 got; shift 2
  got=$(env EVENT_NAME=push REF_NAME=staging ACTOR=budi REPOSITORY=jabardigitalservice/web \
    SHA=abcdef1234567890 SERVICE="REALTIME services" ENVIRONMENT= "$@" bash "$script" 2>&1 |
    python3 -c 'import html, sys; sys.stdout.write(html.unescape(sys.stdin.read()))')
  if [ "$got" = "$want" ]; then echo "ok    $name"; else printf 'FAIL  %s:\n--- got\n%s\n--- want\n%s\n' "$name" "$got" "$want"; fail=1; fi
}

# msg <environment> <actor> <service>: the JSA format with the commit link abcdef1.
msg() {
  printf 'Update to <b>%s</b>!!!\n<b>%s</b> has updated <b>%s</b>.\n\nSee update: https://github.com/jabardigitalservice/web/commit/abcdef1' "$1" "$2" "$3"
}

expect "push branch: environment = branch name" "$(msg staging budi 'REALTIME services')"
expect "release: environment = production" "$(msg production budi 'REALTIME services')" EVENT_NAME=release REF_NAME=v1.2.3
expect "environment input wins" "$(msg uat budi 'REALTIME services')" ENVIRONMENT=uat
expect "HTML characters are escaped" "$(msg 'a&amp;b' 'x&lt;y&gt;' 'web &amp; &lt;api&gt;')" ENVIRONMENT='a&b' ACTOR='x<y>' SERVICE='web & <api>'
expect "curly braces are not read as a template" "$(msg staging budi 'a &#123;&#123;x&#125;&#125;')" SERVICE='a {{x}}'

exit $fail
