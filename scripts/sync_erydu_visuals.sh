#!/usr/bin/env bash
# Pull the signed-off, deterministic Erydu master-art export from the backend.
# Run on the Mac before an app release: scripts/sync_erydu_visuals.sh <version>
set -euo pipefail
VERSION="${1:-v58114a5a06ae}"
if [[ ! "$VERSION" =~ ^v[a-f0-9]{12}$ ]]; then
  echo "Expected a version such as v58114a5a06ae" >&2
  exit 2
fi
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
if [[ -f "$ROOT/assets/icons/erydu3d/manifest.json" ]] &&
   python3 - "$ROOT/assets/icons/erydu3d/manifest.json" "$VERSION" <<'CHECK'
import json,sys
try:
 m=json.load(open(sys.argv[1]))
 assert m['version']==sys.argv[2]
 assert len(m['core'])>=10 and len(m['emoji'])>=100
except Exception:sys.exit(1)
CHECK
then
  echo "Already synchronized with the Erydu master artwork release: $VERSION"
  exit 0
fi
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
URL="https://erydu.com/erydu3d/exports/$VERSION-flutter.tar.gz"
curl --fail --location --silent --show-error --retry 2 --max-time 90 \
  --output "$STAGE/art.tar.gz" "$URL"
python3 - "$STAGE/art.tar.gz" "$VERSION" <<'PY'
import sys,json,tarfile
archive,version=sys.argv[1:]
with tarfile.open(archive,'r:gz') as tar:
 names=tar.getnames()
 allowed='assets/icons/erydu3d/'
 if any(not n.startswith(allowed) or '..' in n.split('/') for n in names):
  raise SystemExit('Unexpected archive path: refusing unsafe extraction')
 obj=json.load(tar.extractfile(allowed+'manifest.json'))
 if obj['version']!=version or len(obj['core'])<10 or len(obj['emoji'])<100:
  raise SystemExit('Mismatched or incomplete artwork archive')
 print('Verified shared release',obj['version'],len(obj['core']),'icons',len(obj['emoji']),'emojis')
PY
mkdir -p "$STAGE/unpacked"
tar -xzf "$STAGE/art.tar.gz" -C "$STAGE/unpacked"
NEW="$STAGE/unpacked/assets/icons/erydu3d"
CURRENT="$ROOT/assets/icons/erydu3d"
BACKUP="/path/to/local/workspace/erydu-visuals-backups"
mkdir -p "$BACKUP"
STAMP=$(date +%Y%m%d-%H%M%S)
if [[ -d "$CURRENT" ]]; then
  tar -czf "$BACKUP/visuals-before-$VERSION-$STAMP.tar.gz" -C "$ROOT" assets/icons/erydu3d
  mv "$CURRENT" "$STAGE/previous"
fi
mkdir -p "$ROOT/assets/icons"
mv "$NEW" "$CURRENT"
echo "Installed artwork $VERSION in $CURRENT"
echo 'Run flutter test --no-pub before publishing an app update.'
