#!/usr/bin/env bash
# Prints the JSA deploy notification for the `message` input of appleboy/telegram-action (HTML format).
# Env: EVENT_NAME, REF_NAME, ACTOR, REPOSITORY, SHA, SERVICE, ENVIRONMENT (empty = from the event).
set -euo pipefail

# Outside values become Telegram HTML text. & < > are escaped. { } become numeric entities, so they are not read as a template.
# Use sed: in bash 5.2+, & in the replacement of ${x//a/b} means the matched text.
escape_html() {
  printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/{/\&#123;/g' -e 's/}/\&#125;/g'
}

environment=${ENVIRONMENT:-}
if [ -z "$environment" ]; then
  if [ "$EVENT_NAME" = release ]; then environment=production; else environment=$REF_NAME; fi
fi

# drone-telegram (behind appleboy/telegram-action) runs html.UnescapeString before it sends,
# so each & is escaped one more time. The entities above then reach Telegram unchanged.
printf 'Update to <b>%s</b>!!!\n<b>%s</b> has updated <b>%s</b>.\n\nSee update: https://github.com/%s/commit/%s\n' \
  "$(escape_html "$environment")" "$(escape_html "$ACTOR")" "$(escape_html "$SERVICE")" "$REPOSITORY" "${SHA::7}" |
  sed -e 's/&/\&amp;/g'
