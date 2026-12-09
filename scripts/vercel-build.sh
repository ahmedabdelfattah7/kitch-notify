#!/usr/bin/env bash
# Vercel build: installs the pinned Flutter SDK and builds the web app.
# Production deploys use config/prod.json, every other deploy (previews)
# config/preview.json. Both hold public values only.
set -euo pipefail

FLUTTER_VERSION="$(sed -n 's/.*"flutter": *"\([^"]*\)".*/\1/p' .fvmrc)"
FLUTTER_DIR="${HOME}/flutter-${FLUTTER_VERSION}"

if [ ! -x "${FLUTTER_DIR}/bin/flutter" ]; then
  git clone --depth 1 --branch "${FLUTTER_VERSION}" \
    https://github.com/flutter/flutter.git "${FLUTTER_DIR}"
fi
export PATH="${FLUTTER_DIR}/bin:${PATH}"

flutter config --no-analytics >/dev/null
flutter --version

if [ "${VERCEL_ENV:-}" = "production" ]; then
  DEFINES=config/prod.json
else
  DEFINES=config/preview.json
fi
echo "Building with ${DEFINES}"

flutter pub get
flutter build web --release \
  --no-web-resources-cdn \
  --no-source-maps \
  --dart-define-from-file="${DEFINES}"
