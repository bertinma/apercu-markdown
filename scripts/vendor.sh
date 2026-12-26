#!/bin/bash
# Télécharge les bibliothèques embarquées, aux versions épinglées, depuis jsDelivr.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p Resources/vendor/fonts
cd Resources/vendor

# Écrit à côté puis renomme : un téléchargement interrompu ne laisse pas un fichier tronqué en place.
get() { curl -fsSL --retry 3 -o "$2.part" "https://cdn.jsdelivr.net/npm/$1"; mv -f "$2.part" "$2"; }

get marked@18.4.4/lib/marked.umd.js marked.umd.js
get @highlightjs/cdn-assets@11.13.0/highlight.min.js highlight.min.js
get @highlightjs/cdn-assets@11.13.0/styles/atom-one-light.min.css atom-one-light.min.css
get @highlightjs/cdn-assets@11.13.0/styles/atom-one-dark.min.css atom-one-dark.min.css
get katex@0.19.2/dist/katex.min.js katex.min.js
get katex@0.19.2/dist/katex.min.css katex.min.css
for name in AMS-Regular Caligraphic-Bold Caligraphic-Regular Fraktur-Bold Fraktur-Regular \
            Main-Bold Main-BoldItalic Main-Italic Main-Regular Math-BoldItalic Math-Italic \
            SansSerif-Bold SansSerif-Italic SansSerif-Regular Script-Regular \
            Size1-Regular Size2-Regular Size3-Regular Size4-Regular Typewriter-Regular; do
  get "katex@0.19.2/dist/fonts/KaTeX_$name.woff2" "fonts/KaTeX_$name.woff2"
done
get mermaid@13.0.0/dist/mermaid.min.js mermaid.min.js
