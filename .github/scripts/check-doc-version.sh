#!/usr/bin/env bash
# Checks that the Aegis refs in the README and the skill use the major of the plugin's version.
set -o pipefail
# shortcut: a bare `vN` in the text is not checked, widen the pattern if one goes stale.
major=$(jq -r '.version | split(".")[0]' .claude-plugin/plugin.json) || exit 2
# A ref is an Aegis "uses" value, or a version written as `@vN...` in the text.
# git grep exits 1 for no match. A higher code is an error, and the check must fail.
# shellcheck disable=SC2016 # the backtick is part of the pattern
{ git grep -noE '(jabardigitalservice/aegis/[^ @`]+|`)@v[0-9]+' -- README.md skills; [ $? -le 1 ]; } |
  awk -v want="@v$major" '{ ref = $0; sub(/.*@/, "@", ref); if (ref != want) { print; bad = 1 } }
    END { if (bad) { print "These refs do not use " want "."; exit 1 } }'
