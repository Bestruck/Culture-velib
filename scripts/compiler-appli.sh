#!/usr/bin/env bash
# Vérifie, teste et compile l'application mobile dans Docker (rien à installer sur le PC).
#   bash scripts/compiler-appli.sh                         -> mobile/culture-velib.apk
#   BOUTIQUE_URL=https://... bash scripts/compiler-appli.sh   pour une autre adresse
set -euo pipefail
export MSYS_NO_PATHCONV=1   # Git Bash sous Windows : ne pas réécrire les chemins

DIR="$(cd "$(dirname "$0")/.." && pwd)"
if command -v cygpath >/dev/null 2>&1; then DIR="$(cygpath -m "$DIR")"; fi

# Les volumes gardent les téléchargements et la clé de signature de développement :
# une nouvelle version de l'APK peut ainsi s'installer par-dessus l'ancienne.
docker run --rm \
  -v "$DIR/mobile:/source" \
  -v cv_flutter_travail:/travail -v cv_flutter_pub:/root/.pub-cache \
  -v cv_flutter_sdk:/opt/android-sdk-linux -v cv_flutter_gradle:/root/.gradle -v cv_flutter_android:/root/.android \
  -e BOUTIQUE_URL="${BOUTIQUE_URL:-http://10.0.2.2:8080}" \
  ghcr.io/cirruslabs/flutter:stable bash -euc '
    rm -rf /travail/lib /travail/test /travail/assets /travail/android
    cp -r /source/lib /source/test /source/assets /source/android /source/pubspec.yaml /source/analysis_options.yaml /travail/
    [ ! -f /source/pubspec.lock ] || cp /source/pubspec.lock /travail/
    cd /travail
    flutter pub get
    flutter analyze
    flutter test
    flutter build apk --release --dart-define=BOUTIQUE_URL="$BOUTIQUE_URL"
    cp build/app/outputs/flutter-apk/app-release.apk /source/culture-velib.apk
    cp pubspec.lock /source/pubspec.lock'

echo "APK prêt : mobile/culture-velib.apk"
