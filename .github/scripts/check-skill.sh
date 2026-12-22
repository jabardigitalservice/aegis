#!/usr/bin/env bash
# Rejects merge conflict markers in tracked files, and skill frontmatter that an agent cannot read.
git grep -nIE '^(<{7}|>{7})( |$)'
case $? in
  0) echo "Merge conflict markers found on the lines above. Resolve the conflict." >&2; exit 1 ;;
  1) ;;
  *) echo "git grep failed. The skill check cannot examine the files." >&2; exit 2 ;;
esac

ruby -ryaml -e '
  bad = Dir.glob("skills/*/SKILL.md").reject do |file|
    front = File.read(file, encoding: "utf-8")[/\A---\n(.*?)\n---$/m, 1]
    data = front && YAML.safe_load(front)
    data.is_a?(Hash) && %w[name description].all? { |key| data[key].is_a?(String) }
  rescue Psych::Exception => e
    warn e.message
    false
  end
  bad.each { |file| warn "#{file}: the frontmatter needs a YAML name and description." }
  exit bad.empty? ? 0 : 1
'
