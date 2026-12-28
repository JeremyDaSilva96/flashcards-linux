#!/bin/sh
# Vérifie que la source et la page déployée sont identiques et que le JS est syntaxiquement valide.
set -eu
cd "$(dirname "$0")"
cmp -s flashcards.html index.html || { echo "ERREUR : flashcards.html et index.html diffèrent (faire cp flashcards.html index.html)."; exit 1; }
TMP="${TMPDIR:-/tmp}/pencards-check-$$.js"
python3 - "$TMP" <<'PY'
import re, sys
s = open('flashcards.html', encoding='utf-8').read()
m = re.search(r'<script>(.*?)</script>', s, re.S)
open(sys.argv[1], 'w', encoding='utf-8').write(m.group(1))
PY
VERIFIER=""
if command -v node >/dev/null 2>&1; then
  node --check "$TMP"
  VERIFIER="node --check"
elif [ -x /System/Library/Frameworks/JavaScriptCore.framework/Versions/Current/Helpers/jsc ]; then
  # jsc exécute le script : il s'arrête sur `document` après avoir validé toute la syntaxe.
  # Toute autre erreur (SyntaxError, etc.) fait échouer la vérification.
  OUT=$(/System/Library/Frameworks/JavaScriptCore.framework/Versions/Current/Helpers/jsc -e "load('$TMP')" 2>&1 || true)
  case "$OUT" in
    *"Can't find variable: document"*) ;;
    *) echo "ERREUR JS :"; echo "$OUT"; rm -f "$TMP"; exit 1 ;;
  esac
  VERIFIER="jsc"
fi
rm -f "$TMP"
if [ -n "$VERIFIER" ]; then
  echo "OK : fichiers identiques et JS syntaxiquement valide ($VERIFIER)."
else
  echo "OK : fichiers identiques (aucun vérificateur JS trouvé : node ou jsc requis)."
fi
