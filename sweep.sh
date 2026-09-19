#!/bin/bash
# Full quality sweep: format → analyze → tests → coverage
set -e
echo "═══ 1. FORMAT ═══"
dart format .
echo ""
echo "═══ 2. ANALYZE + TEST + COVERAGE ═══"
dart run flutter_ci_guard --min-coverage 40
