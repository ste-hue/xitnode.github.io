#!/bin/bash
# Test di sync-drafts.sh. Ogni caso usa un remoto bare e un clone temporanei.
# Uso: bash tests/sync-drafts.test.sh
set -u

SCRIPT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/sync-drafts.sh"
ROOT="$(mktemp -d)"
trap 'rm -rf "$ROOT"' EXIT
FAILED=0
N=0

# Crea remoto + clone. Lascia la shell dentro il clone.
setup() {
  N=$((N + 1))
  local base="$ROOT/$N"
  mkdir -p "$base"
  git init -q --bare -b main "$base/remote.git"
  git clone -q "$base/remote.git" "$base/clone" 2>/dev/null
  cd "$base/clone" || exit 1
  git checkout -q -b main 2>/dev/null || true
  git config user.email test@example.com
  git config user.name test
  echo "_site/" > .gitignore
  cp "$SCRIPT" sync-drafts.sh
  mkdir -p _drafts
  git add .gitignore sync-drafts.sh
  git commit -q -m init
  git push -q origin main
  BASE="$base"
}

draft() { printf -- '---\ntitle: %s\n---\n' "$1" > "_drafts/$1"; }
run() { ./sync-drafts.sh "$@" >"$BASE/out.log" 2>&1; echo $?; }
remote_files() { git fetch -q origin && git ls-tree -r --name-only origin/main; }
count() { git rev-list --count HEAD; }

check() { # nome, condizione già valutata (0 = ok)
  if [ "$2" -eq 0 ]; then echo "PASS $1"; else echo "FAIL $1"; FAILED=1; sed 's/^/    /' "$BASE/out.log" 2>/dev/null; fi
}

# no_arg
setup; before=$(count); rc=$(run)
[ "$rc" -eq 2 ] && [ "$(count)" -eq "$before" ]; check no_arg $?

# rejects_path
setup; mkdir -p _drafts/sub _posts; draft sub/x.md 2>/dev/null; echo x > _posts/x.md
rc1=$(run ../_posts/x.md); rc2=$(run sub/x.md)
[ "$rc1" -eq 2 ] && [ "$rc2" -eq 2 ]; check rejects_path $?

# missing_file
setup; rc=$(run nope.md)
[ "$rc" -eq 1 ]; check missing_file $?

# only_named_file
setup; draft a.md; draft b.md; rc=$(run a.md); files=$(remote_files)
[ "$rc" -eq 0 ] && echo "$files" | grep -qx "_drafts/a.md" && ! echo "$files" | grep -qx "_drafts/b.md" \
  && git status --porcelain | grep -qx "?? _drafts/b.md"; check only_named_file $?

# remote_ahead
setup
git clone -q "$BASE/remote.git" "$BASE/other" && (cd "$BASE/other" && git config user.email o@example.com && git config user.name o \
  && echo tracker > tracker.txt && git add tracker.txt && git commit -q -m other && git push -q origin main)
draft a.md; rc=$(run a.md); files=$(remote_files)
[ "$rc" -eq 0 ] && echo "$files" | grep -qx "_drafts/a.md" && echo "$files" | grep -qx "tracker.txt"; check remote_ahead $?

# dirty_tree (con remoto avanti, così il rebase deve davvero mettere da parte la modifica)
setup
git clone -q "$BASE/remote.git" "$BASE/other" && (cd "$BASE/other" && git config user.email o@example.com && git config user.name o \
  && echo tracker > tracker.txt && git add tracker.txt && git commit -q -m other && git push -q origin main)
echo ".superpowers/" >> .gitignore; draft a.md; rc=$(run a.md); git fetch -q origin
[ "$rc" -eq 0 ] && [ "$(git diff --name-only)" = ".gitignore" ] \
  && [ "$(git show origin/main:.gitignore)" = "_site/" ] \
  && remote_files | grep -qx "_drafts/a.md"; check dirty_tree $?

# rerun_pushes_pending
setup; draft a.md; git add _drafts/a.md; git commit -q -m "draft: a.md"; rc=$(run a.md)
[ "$rc" -eq 0 ] && remote_files | grep -qx "_drafts/a.md"; check rerun_pushes_pending $?

# unchanged_file
setup; draft a.md; rc0=$(run a.md); before=$(count); rc=$(run a.md)
[ "$rc0" -eq 0 ] && [ "$rc" -eq 0 ] && [ "$(count)" -eq "$before" ]; check unchanged_file $?

exit $FAILED
