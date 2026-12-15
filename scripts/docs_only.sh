#!/usr/bin/env bash
# By hand: git diff --name-only --no-renames origin/main...HEAD | ./scripts/docs_only.sh
# Exit 0 for docs only. In CI use --scope0 with NUL-delimited Git paths and print
# docs, ui or full. A rename must supply BOTH paths. Uncertain input needs the full gate.
set -uo pipefail

delimiter=$'\n'
case "${1:-}" in
  --scope0) delimiter='' ;;
  '') ;;
  *) echo "usage: scripts/docs_only.sh [--scope0]" >&2; exit 2 ;;
esac

scope=docs
count=0
while IFS= read -r -d "$delimiter" path || [ -n "$path" ]; do
  count=$((count + 1))
  case "$path" in
    # The content tests and unit art tests read these fixtures directly.
    docs/ideation-track-2/tribes/*/units.json | tools/art/waiting.txt) scope=full ;;
    docs/* | *.md | tools/art/* | tools/research/* | tools/folio/* | tools/assets/manifest.tsv) ;;
    # The bot-only soak loads rules, card definitions and core test content. The
    # live game, screens, all GUT suites, replay and pixel tests still run here.
    src/glass/* | src/screens/* | src/sound/* | assets/glass/* | assets/units/* | assets/audio/* | \
    tests/glass/* | tests/screens/* | tests/sound/*)
      if [ "$scope" = docs ]; then scope=ui; fi
      ;;
    *) scope=full ;;
  esac
done
if [ "$count" -eq 0 ]; then scope=full; fi
if [ -z "$delimiter" ]; then
  echo "$scope"
else
  echo "$scope: $count file(s)"
  [ "$scope" = docs ]
fi
