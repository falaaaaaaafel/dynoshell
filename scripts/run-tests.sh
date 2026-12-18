#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

python3 -I scripts/validate-static.py

for test in tests/unit/*.test.cjs; do
    node "$test"
done

# Headless Qt Quick regression harness. Needs PySide6; skips itself if missing.
python3 -I tests/harness/run.py --python "${QTPY:-python3}"
python3 -I tests/harness/weather_service_test.py --python "${QTPY:-python3}"
python3 -I tests/harness/toggles_service_test.py --python "${QTPY:-python3}"
python3 -I tests/harness/levels_service_test.py --python "${QTPY:-python3}"
python3 -I tests/harness/config_service_test.py --python "${QTPY:-python3}"

for script in scripts/*.sh; do
    bash -n "$script"
done

echo "All available static and unit checks passed."
echo "QML runtime, qmllint and compositor tests must be run on the target system (see docs/TESTING.md)."
