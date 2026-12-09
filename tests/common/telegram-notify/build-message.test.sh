#!/usr/bin/env bash
# Uji pembentukan pesan notifikasi deploy JSA common/telegram-notify.
set -u
script="$(dirname "$0")/../../../common/telegram-notify/build-message.sh"
fail=0

# expect <nama kasus> <HTML yang diterima Telegram> <VAR=nilai...>: jalankan script dengan env dasar + override.
# Output script lewat html.unescape dulu, meniru drone-telegram (di balik appleboy/telegram-action) sebelum mengirim.
expect() {
  local name=$1 want=$2 got; shift 2
  got=$(env EVENT_NAME=push REF_NAME=staging ACTOR=budi REPOSITORY=jabardigitalservice/web \
    SHA=abcdef1234567890 SERVICE="REALTIME services" ENVIRONMENT= "$@" bash "$script" 2>&1 |
    python3 -c 'import html, sys; sys.stdout.write(html.unescape(sys.stdin.read()))')
  if [ "$got" = "$want" ]; then echo "ok    $name"; else printf 'GAGAL %s:\n--- dapat\n%s\n--- harap\n%s\n' "$name" "$got" "$want"; fail=1; fi
}

# msg <environment> <actor> <service>: format JSA dengan link commit abcdef1.
msg() {
  printf 'Update to <b>%s</b>!!!\n<b>%s</b> has updated <b>%s</b>.\n\nSee update: https://github.com/jabardigitalservice/web/commit/abcdef1' "$1" "$2" "$3"
}

expect "push branch: environment = nama branch" "$(msg staging budi 'REALTIME services')"
expect "release: environment = production" "$(msg production budi 'REALTIME services')" EVENT_NAME=release REF_NAME=v1.2.3
expect "environment dari input menang" "$(msg uat budi 'REALTIME services')" ENVIRONMENT=uat
expect "karakter HTML di-escape" "$(msg 'a&amp;b' 'x&lt;y&gt;' 'web &amp; &lt;api&gt;')" ENVIRONMENT='a&b' ACTOR='x<y>' SERVICE='web & <api>'
expect "kurung kurawal tidak terbaca sebagai template" "$(msg staging budi 'a &#123;&#123;x&#125;&#125;')" SERVICE='a {{x}}'

exit $fail
