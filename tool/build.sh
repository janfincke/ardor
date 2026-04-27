#!/usr/bin/env bash
set -euo pipefail

# Generate build-time constants
dart tool/generate_build_info.dart

# Forward to Flutter build with all arguments
flutter build "$@"
