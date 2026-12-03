#!/usr/bin/env bash
set -euo pipefail

# Cloudflare Pages' Git build image does not provide the Flutter SDK by default.
# Install the stable SDK into the ephemeral build container, then build from the
# Flutter project root (apps/flutter_app).
FLUTTER_HOME="${FLUTTER_HOME:-$HOME/flutter}"
if ! command -v flutter >/dev/null 2>&1; then
  if [ ! -x "$FLUTTER_HOME/bin/flutter" ]; then
    git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "$FLUTTER_HOME"
  fi
  export PATH="$FLUTTER_HOME/bin:$PATH"
fi

flutter config --no-analytics
flutter --version

# The repository intentionally does not check in generated platform runners.
web_runner="$(mktemp -d)"
trap 'rm -rf "$web_runner"' EXIT
flutter create --platforms=web --org id.my --project-name animeku "$web_runner"
cp -R "$web_runner/web" .
cp assets/branding/animeku-icon.png web/favicon.png
mkdir -p web/icons
cp assets/branding/animeku-icon.png web/icons/animeku-icon.png

python3 - <<'PY'
import json
import re
from pathlib import Path

index = Path('web/index.html')
index.write_text(re.sub(r'<title>.*?</title>', '<title>AnimeKu — Your Anime Universe</title>', index.read_text(), flags=re.S))
manifest_path = Path('web/manifest.json')
manifest = json.loads(manifest_path.read_text())
manifest['name'] = 'AnimeKu — Your Anime Universe'
manifest['short_name'] = 'AnimeKu'
manifest['theme_color'] = '#090914'
manifest['background_color'] = '#090914'
manifest.setdefault('icons', []).append({
    'src': 'icons/animeku-icon.png',
    'sizes': '1024x1024',
    'type': 'image/png',
    'purpose': 'any maskable',
})
manifest_path.write_text(json.dumps(manifest, indent=2) + '\n')
PY

flutter pub get
flutter analyze
flutter test
flutter build web --release --base-href "/" \
  --dart-define="BACKEND_API_BASE_URL=${BACKEND_API_BASE_URL:-}" \
  --dart-define="GOOGLE_WEB_CLIENT_ID=${GOOGLE_WEB_CLIENT_ID:-}"
test -s build/web/index.html
