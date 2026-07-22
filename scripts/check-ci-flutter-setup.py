# Requires: none (stdlib only). Exit 1 = red (CI would fail Install dependencies).
# Asserts: if workflow runs `flutter ...`, it must install Flutter (not Dart-only).

from pathlib import Path
import re
import sys

wf = Path(".github/workflows/dart.yml")
if not wf.exists():
    print(f"FAIL: missing {wf}")
    sys.exit(1)

text = wf.read_text(encoding="utf-8")

uses_flutter_cmd = bool(re.search(r"(?m)^\s*run:\s*flutter\b", text))
# flutter-action / setup-flutter style installers
sets_up_flutter = bool(
    re.search(r"subosito/flutter-action|flutter-actions/setup-flutter|setup-flutter", text, re.I)
)
sets_up_dart_only = bool(re.search(r"dart-lang/setup-dart", text)) and not sets_up_flutter

print(f"uses_flutter_cmd={uses_flutter_cmd}")
print(f"sets_up_flutter={sets_up_flutter}")
print(f"sets_up_dart_only={sets_up_dart_only}")

# Exact CI symptom class: flutter invoked without Flutter SDK on PATH
if uses_flutter_cmd and not sets_up_flutter:
    print(
        "LOOP RED: workflow runs `flutter` but never installs Flutter "
        "(CI: flutter: command not found on Install dependencies)"
    )
    sys.exit(1)

if sets_up_dart_only and re.search(r"(?m)^\s*run:\s*dart pub get\b", text):
    print(
        "LOOP RED: dart pub get with Dart-only setup on a Flutter project "
        "(CI: Flutter SDK is not available)"
    )
    sys.exit(1)

print("LOOP GREEN: Flutter install step present before flutter commands")
sys.exit(0)
