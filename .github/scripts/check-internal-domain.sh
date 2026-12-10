#!/usr/bin/env bash
# Rejects internal domains (digitalservice and jabarprov, with subdomains) in tracked files. The check skips binary files (-I).
# The dots in the pattern are escaped, so this script does not flag itself.
git grep -nIiE 'digitalservice\.id|jabarprov\.go\.id'
case $? in
  0) echo "Internal domain found on the lines above. Replace it with a neutral example, such as registry.example.com." >&2; exit 1 ;;
  1) exit 0 ;;
  *) echo "git grep failed. The internal domain check cannot examine the files." >&2; exit 2 ;;
esac
