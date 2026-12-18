#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

python3 scripts/validate-static.py
node tests/unit/calculator.test.cjs
node tests/unit/color-math.test.cjs
bash -n scripts/check-dependencies.sh scripts/install.sh scripts/uninstall.sh

echo "All available static and unit checks passed."
echo "QML runtime, qmllint and compositor tests must be run on the target system."
