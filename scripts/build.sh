#!/bin/bash
# Assemble et signe l'application et son extension avec les seuls Command Line Tools.
# Affiche le chemin de l'application construite.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f Resources/vendor/mermaid.min.js ] || scripts/vendor.sh

# Hors du projet : iCloud ajoute dans Documents des attributs que la signature refuse.
out="$HOME/Library/Caches/apercu-markdown/app"
# Nom de dossier sans accent : avec un « ç », macOS ne retrouve pas la fiche de l'extension et elle plante.
app="$out/Apercu Markdown.app"
ext="$app/Contents/PlugIns/ApercuMarkdownQL.appex"
rm -rf "$HOME/Library/Caches/apercu-markdown/app"
mkdir -p "$app/Contents/MacOS" "$ext/Contents/MacOS" "$ext/Contents/Resources"

# Pour le Mac qui construit : puce Apple (arm64) ou Intel (x86_64).
swift=(swiftc -O -target "$(uname -m)-apple-macos14.0")
"${swift[@]}" App/main.swift -o "$app/Contents/MacOS/ApercuMarkdown"
"${swift[@]}" -parse-as-library -application-extension -module-name ApercuMarkdownQL \
  Core/*.swift QuickLook/PreviewViewController.swift \
  -Xlinker -e -Xlinker _NSExtensionMain -o "$ext/Contents/MacOS/ApercuMarkdownQL"

cp App/Info.plist "$app/Contents/Info.plist"
ditto --norsrc --noextattr App/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
cp QuickLook/Info.plist "$ext/Contents/Info.plist"
ditto --norsrc --noextattr Resources "$ext/Contents/Resources/Resources"

codesign --force --sign - --entitlements QuickLook/QuickLook.entitlements "$ext"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
echo "$app"
