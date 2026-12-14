#!/bin/sh
# cleanup.sh — à lancer en FIN de séance sur un Mac prêté.
# Avant : dans l'app Mac, bouton « Réinitialiser la centrale » (efface clés, appairage, relais, journal).
# Ce script efface ensuite les traces locales : données de la centrale (si le bouton a été oublié), build et signature.
set -eu
cd "$(dirname "$0")/.."

# Préfixe d'identifiant lu AVANT de supprimer Signing.local.xcconfig (il donne le bundle id de la centrale).
PREFIX=""
if [ -f Config/Signing.local.xcconfig ]; then
  PREFIX=$(sed -n 's/^ROBAIR_BUNDLE_PREFIX *= *//p' Config/Signing.local.xcconfig | head -1)
fi

# C-12 (audit du 13/12) : conteneur sandbox de la centrale (journal, appairage, réglages du relais).
case "$PREFIX" in
  *[!a-zA-Z0-9.-]*|"") echo "Préfixe introuvable : conteneur de la centrale non effacé (utilisez le bouton « Réinitialiser la centrale »)." >&2 ;;
  *)
    CONTAINER="$HOME/Library/Containers/$PREFIX.Centrale"
    if [ -d "$CONTAINER" ]; then
      rm -rf "$CONTAINER" 2>/dev/null && echo "Conteneur de la centrale effacé." \
        || echo "Conteneur protégé par macOS : effacez-le avec « Réinitialiser la centrale »." >&2
    fi ;;
esac

# C-12 : éléments de trousseau de la centrale. Seuls ceux du trousseau « classique » (repli, voir F2)
# sont accessibles en ligne de commande ; ceux du trousseau protégé ne partent qu'avec le bouton de l'app.
for SERVICE in robair.mac.identity robair.mac.enc; do
  while security delete-generic-password -s "$SERVICE" >/dev/null 2>&1; do :; done
done

rm -f Config/Signing.local.xcconfig
rm -rf RobAirKit/.build
rm -rf "$HOME/Library/Developer/Xcode/DerivedData"/RobAir-*
echo "Nettoyé. Pensez à : git push, puis vous déconnecter de votre compte Apple dans Xcode > Settings > Accounts."
