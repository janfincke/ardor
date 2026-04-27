# Plan: Auto-Update Commit Hash

## Context

`lib/constants/strings.dart` currently hardcodes `appCommitHash = '1a840e1'`. This drifts from the actual HEAD on every commit. The goal is to surface the real git short hash in the Settings footer at build time without manual edits.

## Approach

Build-time generation: a small Dart script writes `lib/generated/build_info.dart` from `git rev-parse --short HEAD`. The generated file is gitignored. The app imports the generated constant. Developers and CI run the script before `flutter build`.

---

## Task 1: Create build-time hash generator

**Context**
No automation exists yet. We need a script that reads the current git HEAD and emits a Dart file with a const string.

**Acceptance Criteria**

- `tool/generate_build_info.dart` exists and runs with `dart`.
- It executes `git rev-parse --short HEAD` and writes `lib/generated/build_info.dart`.
- The generated file contains a valid Dart constant `const String kCommitHash = '<hash>';`.
- `lib/generated/` is added to `.gitignore`.
- If git is unavailable or the command fails, the script exits non-zero with a clear message.

**Verify**

```bash
dart tool/generate_build_info.dart
cat lib/generated/build_info.dart
```

Expected output: `const String kCommitHash = '4cce0af';` (or current HEAD).

---

## Task 2: Consume generated hash in the UI

**Context**
`settings_screen.dart` currently reads `Strings.appCommitHash`. We will switch it to the generated `kCommitHash` and remove the stale constant.

**Acceptance Criteria**

- `lib/screens/settings_screen.dart` imports `package:ardor/generated/build_info.dart` (or relative path) and displays `kCommitHash`.
- `Strings.appCommitHash` is removed from `lib/constants/strings.dart`.
- No other references to `appCommitHash` remain in `lib/`.
- The Settings footer still renders the short commit hash.

**Verify**

```bash
rg appCommitHash lib/
```

Expected: zero results.

```bash
flutter analyze lib/screens/settings_screen.dart lib/constants/strings.dart
```

Expected: no issues.

---

## Task 3: Wire generator into build workflows

**Context**
The generated file is gitignored, so fresh clones and CI must run the generator before building or the import will be missing.

**Acceptance Criteria**

- `build.sh` (or `tool/build.sh`) exists at repo root and runs:
  1. `dart tool/generate_build_info.dart`
  2. `flutter build apk` (or `flutter build` with forwarded args)
- README.md is updated with a one-liner: run `dart tool/generate_build_info.dart` before `flutter build`.
- If CI exists (GitHub Actions, etc.), its build step runs the generator before the Flutter build step.
- If no CI exists, the `build.sh` script is sufficient.

**Verify**

```bash
rm -f lib/generated/build_info.dart
bash tool/build.sh --debug
```

Expected: `lib/generated/build_info.dart` is recreated and the Flutter build proceeds.

---

## Dependency Order

1 → 2 → 3

Task 2 needs the generator output format from Task 1. Task 3 needs the import path from Task 2 to document correctly.

---

## Risks

- **Missing generated file on fresh clone**: Mitigated by README docs and `build.sh`.
- **Analyzer failure in IDE before first run**: Mitigated by documenting that the first build/run should execute the generator. Optionally, commit a placeholder `lib/generated/build_info.dart` with `const String kCommitHash = 'dev';` and keep the folder tracked but not the file—however, keeping it fully gitignored is cleaner. We accept the one-time setup cost.
