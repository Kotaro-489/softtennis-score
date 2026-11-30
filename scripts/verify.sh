#!/usr/bin/env bash
set -euo pipefail

python3 "$(dirname "$0")/check_release.py"
python3 -m unittest discover -s "$(dirname "$0")" -p 'test_*.py'
cd "$(dirname "$0")/../app"
flutter pub get
dart format --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
