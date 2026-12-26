#!/bin/bash
# Construit puis installe « Aperçu Markdown » dans /Applications.
set -euo pipefail
cd "$(dirname "$0")/.."
built="$(scripts/build.sh | tail -1)"

rm -rf "/Applications/Apercu Markdown.app"
ditto "$built" "/Applications/Apercu Markdown.app"
# La copie de travail ne doit pas rester déclarée à côté de l'application installée.
rm -rf "$HOME/Library/Caches/apercu-markdown/app"

/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "/Applications/Apercu Markdown.app"
pluginkit -a "/Applications/Apercu Markdown.app/Contents/PlugIns/ApercuMarkdownQL.appex"

# L'enregistrement est asynchrone : on attend qu'il apparaisse avant d'annoncer la réussite.
for _ in 1 2 3 4 5 6 7 8 9 10; do
  if pluginkit -m -i local.apercumarkdown.quicklook | grep -q apercumarkdown; then
    qlmanage -r >/dev/null 2>&1
    echo "Installé. Dans le Finder : sélectionne un fichier .md et appuie sur Espace."
    exit 0
  fi
  sleep 1
done
echo "macOS n'a pas enregistré l'extension. Ouvre « Aperçu Markdown » dans Applications, puis relance ce script." >&2
exit 1
