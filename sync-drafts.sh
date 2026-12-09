#!/bin/bash
# Pubblica un solo draft: commit del file indicato, pull con rebase, push.
# La GitHub Action sposta poi in _posts/ i draft con data <= oggi.
#
# Uso: ./sync-drafts.sh <nome-file.md>
#   <nome-file.md> è un file dentro _drafts/, senza path.
#
# Exit 0: il file è su origin/main.
# Exit 1: il file non è stato pubblicato. Il motivo è su stderr: file
#         inesistente, checkout non su main o bloccato, draft già pubblicato,
#         altri commit locali in attesa, pull o push falliti.
# Exit 2: argomento mancante o non valido.
#
# Un file per volta, di proposito: `git add _drafts/` trascinava nel push
# ogni altro draft presente, e la Action li pubblicava il mattino dopo.

set -e
export GIT_TERMINAL_PROMPT=0

usage() {
  echo "Uso: $0 <nome-file.md> (un file dentro _drafts/, senza path)" >&2
  exit 2
}

fail() {
  echo "sync-drafts: $1" >&2
  exit 1
}

# Qualsiasi comando che fallisce senza un motivo proprio esce comunque con 1.
trap 'echo "sync-drafts: errore inatteso, vedi le righe sopra" >&2; exit 1' ERR

[ "$#" -eq 1 ] || usage
FILE="$1"
# Solo lettere, cifre, punto, trattino, underscore: niente path, niente glob.
case "$FILE" in
  "" | .* | -* | *[!A-Za-z0-9._-]*) usage ;;
  *.md) ;;
  *) usage ;;
esac

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"
DRAFT="_drafts/$FILE"

[ -f "$DRAFT" ] || fail "draft non trovato: $DRAFT"

# Il push porta su origin il branch main locale: fuori da main il commit
# resterebbe altrove e lo script direbbe comunque "fatto".
[ "$(git symbolic-ref --short -q HEAD || true)" = "main" ] \
  || fail "il checkout non è su main"

# Un rebase rimasto a metà o file in conflitto vanno sistemati a mano.
if [ -d "$(git rev-parse --git-path rebase-merge)" ] || [ -d "$(git rev-parse --git-path rebase-apply)" ]; then
  fail "c'è un rebase in corso nel checkout: va chiuso a mano"
fi
[ -z "$(git diff --name-only --diff-filter=U)" ] \
  || fail "ci sono file in conflitto nel checkout: vanno sistemati a mano"

git fetch -q origin main || fail "fetch da origin fallito"

# Draft che esisteva e su origin non c'è più: la Action l'ha già spostato
# in _posts/. Un rebase seguirebbe lo spostamento e modificherebbe il post.
BASE_COMMIT="$(git merge-base HEAD origin/main)" || fail "main locale e origin/main non hanno storia comune"
if git cat-file -e "$BASE_COMMIT:$DRAFT" 2>/dev/null && ! git cat-file -e "origin/main:$DRAFT" 2>/dev/null; then
  fail "$FILE su origin non è più in _drafts/: è già stato pubblicato o rimosso"
fi

# Commit locali mai spinti che toccano altri file partirebbero con questo push.
OTHERS="$(git log --format= --name-only origin/main..HEAD | sort -u | grep -vxF -e "$DRAFT" -e "" || true)"
[ -z "$OTHERS" ] || fail "commit locali non spinti toccano altri file: $(echo $OTHERS)"

git add -- ":(literal)$DRAFT"
if git diff --staged --quiet -- ":(literal)$DRAFT"; then
  echo "Nessuna modifica da committare per $FILE."
else
  # Il pathspec limita il commit a questo file anche se altro è in stage.
  git commit -q -m "draft: $FILE" -- ":(literal)$DRAFT"
  echo "Commit: draft: $FILE"
fi

if ! git pull -q --rebase --autostash origin main; then
  git rebase --abort 2>/dev/null || true
  fail "pull con rebase fallito (conflitto con origin?). Il commit resta in locale"
fi
git push -q origin main || fail "push fallito. Il commit resta in locale"

git cat-file -e "origin/main:$DRAFT" 2>/dev/null || fail "dopo il push $DRAFT non risulta su origin/main"
echo "Push completato: $FILE"

CONFLICTS="$(git diff --name-only --diff-filter=U)"
if [ -n "$CONFLICTS" ]; then
  echo "sync-drafts: $FILE è pubblicato, ma le modifiche locali a $(echo $CONFLICTS) sono in conflitto con origin: vanno sistemate a mano" >&2
fi
