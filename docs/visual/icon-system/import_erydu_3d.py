#!/usr/bin/env python3
"""Legacy entry point: artwork now comes only from the Erydu API master."""
from pathlib import Path
import subprocess, sys
root = Path(__file__).resolve().parents[3]
version = next((x for x in sys.argv[1:] if x.startswith('v')), 'v58114a5a06ae')
raise SystemExit(subprocess.call(['bash', str(root / 'scripts/sync_erydu_visuals.sh'), version]))
