#!/usr/bin/env bash
# Mencetak pesan notifikasi deploy format JSA untuk input `message` appleboy/telegram-action (format HTML).
# Env: EVENT_NAME, REF_NAME, ACTOR, REPOSITORY, SHA, SERVICE, ENVIRONMENT (kosong = dari event).
set -euo pipefail

# Nilai dari luar jadi teks HTML Telegram: & < > di-escape, { } jadi entitas angka agar tidak dibaca sebagai template.
# Pakai sed: di bash 5.2+, & di pengganti ${x//a/b} berarti teks yang cocok.
escape_html() {
  printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/{/\&#123;/g' -e 's/}/\&#125;/g'
}

environment=${ENVIRONMENT:-}
if [ -z "$environment" ]; then
  if [ "$EVENT_NAME" = release ]; then environment=production; else environment=$REF_NAME; fi
fi

# drone-telegram (di balik appleboy/telegram-action) menjalankan html.UnescapeString sebelum mengirim,
# jadi setiap & di-escape sekali lagi agar entitas di atas sampai utuh ke Telegram.
printf 'Update to <b>%s</b>!!!\n<b>%s</b> has updated <b>%s</b>.\n\nSee update: https://github.com/%s/commit/%s\n' \
  "$(escape_html "$environment")" "$(escape_html "$ACTOR")" "$(escape_html "$SERVICE")" "$REPOSITORY" "${SHA::7}" |
  sed -e 's/&/\&amp;/g'
