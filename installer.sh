#!/bin/bash
# Installation silencieuse de « Partage Imprimante » (agent d'impression).
#   curl -fsSL https://fitoussijordan-commits.github.io/partage-imprimante/installer.sh | bash
# Optionnel : adresse du relais à préconfigurer
#   curl -fsSL …/installer.sh | bash -s -- https://adresse-du-relais
# Sans mot de passe administrateur : l'app va dans ~/Applications et démarre
# toute seule à l'ouverture de session (relancée si elle plante).
set -e
SITE="https://fitoussijordan-commits.github.io/partage-imprimante"
# macOS 12 et plus : version complète. macOS 10.13 à 11 : version « ancien Mac »
# (agent d'impression seul, piloté depuis l'icône de la barre des menus).
MAJEUR=$(sw_vers -productVersion | cut -d. -f1)
if [ "$MAJEUR" -ge 12 ] 2>/dev/null; then
  ZIP_URL="$SITE/Partage%20Imprimante.zip"
else
  ZIP_URL="$SITE/Partage%20Imprimante%20ancien.zip"
  echo "→ macOS $(sw_vers -productVersion) : version pour ancien Mac."
fi
DEST="$HOME/Applications"
APP="$DEST/Partage Imprimante.app"
EXE="$APP/Contents/MacOS/PartageImprimante"
LABEL="fr.jordan.partageimprimante"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
RELAIS="${1:-}"

echo "→ Téléchargement…"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
curl -fsSL "$ZIP_URL" -o "$TMP/app.zip"
ditto -x -k "$TMP/app.zip" "$TMP/x"
SRC=$(find "$TMP/x" -maxdepth 3 -name "Partage Imprimante.app" -type d | head -1)
[ -n "$SRC" ] || { echo "Archive invalide"; exit 1; }

echo "→ Installation dans ~/Applications…"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
pkill -x PartageImprimante 2>/dev/null || true
sleep 1
mkdir -p "$DEST"
rm -rf "$APP"
ditto "$SRC" "$APP"
xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true

if [ -n "$RELAIS" ]; then
  defaults write "$LABEL" agent.relais "$RELAIS"
fi

echo "→ Démarrage automatique…"
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>$EXE</string><string>--arriere-plan</string></array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>
  <key>ProcessType</key><string>Interactive</string>
</dict></plist>
PL
launchctl bootstrap "gui/$(id -u)" "$PLIST"

echo "✓ Partage Imprimante est installé et tourne (icône imprimante en haut à droite)."
