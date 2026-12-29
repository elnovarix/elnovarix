#!/usr/bin/env bash
# Validate local Markdown without fetching remote links or executing snippets.
set -euo pipefail
cd "$(dirname "$0")/.."
shopt -s globstar nullglob
files=(*.md docs/**/*.md)
link='\]\(([^)# ]+)'
for file in "${files[@]}"; do
  iconv -f UTF-8 -t UTF-8 "$file" >/dev/null
  if [[ $(wc -m < "$file") -gt 100000 ]] ||
     grep -qE $'\xc3\x82|\xc3\x83|\xef\xbf\xbd' "$file"; then
    echo "Check document encoding $file" >&2
    exit 1
  fi
  while IFS= read -r line || [[ -n $line ]]; do
    while [[ $line =~ $link ]]; do
      path=${BASH_REMATCH[1]}
      line=${line#*"${BASH_REMATCH[0]}"}
      if [[ $path != https://* && ! -e $(dirname "$file")/$path ]]; then
        echo "$file references missing $path" >&2
        exit 1
      fi
    done
  done < "$file"
done
rows=0
while IFS=' ' read -r marker id rest || [[ -n $marker ]]; do
  if [[ $marker == '|' && $id =~ ^[0-9]+$ && $rest == '|'* ]]; then
    ((rows+=1))
    [[ $id == "$rows" ]] || { echo "Expected work item $rows, found $id" >&2; exit 1; }
  fi
done < docs/status.md
[[ $rows == 79 ]] || { echo 'Incomplete engineering ledger' >&2; exit 1; }
echo "Checked ${#files[@]} documents and $rows work items"
