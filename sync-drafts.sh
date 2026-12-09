#!/bin/bash
# Pubblica un solo draft: commit del file indicato, pull con rebase, push.
# La GitHub Action sposta poi in _posts/ i draft con data <= oggi.
#
# Uso: ./sync-drafts.sh <nome-file.md>
#   <nome-file.md> è un file dentro _drafts/, senza path.
#
# Exit 0: il file è su origin/main.
# Exit 1: file inesistente in _drafts/, oppure pull o push falliti.
# Exit 2: argomento mancante o non valido.
#
# Un file per volta, di proposito: `git add _drafts/` trascinava nel push
# ogni altro draft presente, e la Action li pubblicava il mattino dopo.

set -e

usage() {
  echo "Uso: $0 <nome-file.md> (un file dentro _drafts/, senza path)" >&2
  exit 2
}

[ "$#" -eq 1 ] || usage
FILE="$1"
case "$FILE" in
  "" | */* | .* | -*) usage ;;
  *.md) ;;
  *) usage ;;
esac

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

if [ ! -f "_drafts/$FILE" ]; then
  echo "Draft non trovato: _drafts/$FILE" >&2
  exit 1
fi

git add -- "_drafts/$FILE"
if git diff --staged --quiet -- "_drafts/$FILE"; then
  echo "Nessuna modifica da committare per $FILE."
else
  # Il pathspec limita il commit a questo file anche se altro è in stage.
  git commit -q -m "draft: $FILE" -- "_drafts/$FILE"
  echo "Commit: draft: $FILE"
fi

git pull -q --rebase --autostash origin main
git push -q origin main
echo "Push completato: $FILE"
