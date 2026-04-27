# Branding Improvement Plan

## Prerequisites

- Read `docs/branding/spec.md`
- Flutter SDK installed and `flutter doctor` clean
- Android emulator or iOS simulator available for manual verification

---

## Task 1: Centralize strings and rename to "Ardor"

**Context**  
The app currently displays "Gym Tracker" in `MaterialApp.title`, `HomeScreen` app bar, and possibly notifications. We need a single source of truth for the app name and key user-facing copy before restyling screens.

**Acceptance Criteria**

- Create `lib/constants/strings.dart` exposing at minimum:
  - `appName = 'Ardor'`
  - `noProgramsTitle`, `finishSessionTitle`, `abandonSessionTitle`, `abandonSessionBody`
- Replace every literal `'Gym Tracker'` in `lib/` with `Strings.appName` or the literal `'Ardor'` where a const is impractical.
- Update `notification_service.dart` title to `'Ardor'`.

**Verify**

```bash
grep -ri "gym tracker" lib/ || echo "Clean"
```

Must output `Clean`.

---

## Task 2: Add dependencies and asset scaffolding

**Context**  
Typography (Google Fonts), icon generation, and image assets require pubspec changes and directory creation.

**Acceptance Criteria**

- Add `google_fonts: ^6.2.1` to `dependencies` in `pubspec.yaml` (use latest compatible).
- Add `flutter_launcher_icons: ^0.14.0` (or latest stable) to `dev_dependencies`.
- Create `assets/images/` directory.
- Register `assets/images/` under the `flutter:` block in `pubspec.yaml`.

**Verify**

```bash
flutter pub get
ls assets/images/
```

Both succeed without error.

---

## Task 3: Define brand color constants in theme

**Context**  
Expose the brand palette as static constants on `AppTheme` so widgets can reference them before the full theme switch.

**Acceptance Criteria**

- In `lib/theme.dart`, add static `const Color` fields:
  - `brandPrimary = Color(0xFFE85D04)`
  - `brandSecondary = Color(0xFF2B2D42)`
  - `brandAccent = Color(0xFFFAA307)`
  - `success = Color(0xFF2A9D8F)`
  - `error = Color(0xFFE63946)`
  - `darkBackground = Color(0xFF121212)`
- Do **not** change existing `light` / `dark` getters yet; app appearance stays identical.

**Verify**

```bash
flutter build apk --debug
```

Build completes successfully. App runs and looks unchanged.

---

## Task 4: Switch to brand ColorScheme and typography

**Context**  
Replace seed-generated deepPurple with the manual brand palette and apply Inter typography.

**Acceptance Criteria**

- `AppTheme.light` uses a manual `ColorScheme` (light brightness) mapped from brand constants.
- `AppTheme.dark` uses a manual `ColorScheme` (dark brightness) with `background`/`surface` near `darkBackground`, not pure black.
- `textTheme` is set via `GoogleFonts.interTextTheme(ThemeData.light().textTheme)` (or dark equivalent) and merged so headlines are bold.
- `appBarTheme.titleTextStyle` uses the heading face and `colorScheme.onSurface`.
- `useMaterial3: true` remains.

**Verify**

- Run app. Toggle Settings → Theme → Light / Dark / System.
- Confirm primary buttons and indicators render orange (`#E85D04`).
- Confirm text is readable on both backgrounds.

---

## Task 5: Generate app icon

**Context**  
Replace default Flutter icons with an adaptive Ardor mark.

**Acceptance Criteria**

- Place a source icon image at `assets/images/logo_mark.png` (minimum 1024×1024, transparent background, centered safe zone).
- Create `flutter_launcher_icons.yaml` at repo root:
  - `image_path: "assets/images/logo_mark.png"`
  - `adaptive_icon_background: "#2B2D42"`
  - `adaptive_icon_foreground: "assets/images/logo_mark.png"`
- Run generator; overwrite Android and iOS icon sets.

**Verify**

```bash
flutter pub run flutter_launcher_icons
```

Check timestamps on:

- `android/app/src/main/res/mipmap-hdpi/ic_launcher.png`
- `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png`
  Both updated. Install on device/emulator; home screen shows new icon.

---

## Task 6: Splash screen

**Context**  
Cold launch currently shows a plain white/black window. Brand it with the mark and secondary background.

**Acceptance Criteria**

- Add `flutter_native_splash: ^2.4.0` (or latest) to `dev_dependencies`.
- Create `flutter_native_splash.yaml`:
  - `color: "#2B2D42"`
  - `image: assets/images/logo_mark.png`
  - `android_12: { image: assets/images/logo_mark.png, icon_background_color: "#2B2D42" }`
- Run generator.
- Verify `android/app/src/main/res/drawable*/launch_background.xml` and iOS `LaunchScreen.storyboard` reference branded assets.

**Verify**

```bash
flutter pub run flutter_native_splash:create
```

Cold-launch app on Android (light and dark OS mode) and iOS. Branded splash appears before first Flutter frame.

---

## Task 7: In-app brand elements — home, empty states, status bar

**Context**  
Apply brand visuals to the highest-traffic surfaces now that theme and assets exist.

**Acceptance Criteria**

- `HomeScreen` app bar title renders bold "Ardor" in heading font (via `appBarTheme` or explicit style).
- Empty program list:
  - Icon uses `AppTheme.brandPrimary` instead of `Colors.grey`.
  - Copy reads `Strings.noProgramsTitle` (e.g., `"No programs yet. Build your first routine."`).
- Replace any hardcoded `Colors.green` / `Colors.grey` in `SessionStatusBar` with semantic theme colors.
- Ensure `CircularProgressIndicator` instances inherit `colorScheme.primary` (no hardcoded overrides).

**Verify**

- Open app on empty database → see orange icon and branded copy.
- Start a session → return to home → inspect status bar colors match theme.
- Check dark mode variants.

---

## Task 8: Settings About section and voice copy sweep

**Context**  
Close the loop on brand voice and add an About surface.

**Acceptance Criteria**

- `SettingsScreen` bottom contains an "About" `Card` with:
  - App name `Strings.appName`
  - Version string from `pubspec.yaml` (use `package_info_plus` or hardcode if avoiding new deps)
  - Small logo mark image
- All alert/dialog strings sourced from `lib/constants/strings.dart`:
  - Finish session title + body
  - Abandon session title + body
- Copy tone is concise and motivational (spec requirement 7).

**Verify**

- Navigate to Settings → scroll to bottom → see About card with logo and version.
- Trigger finish and abandon dialogs → copy matches `strings.dart` and sounds on-brand.

---

## Task 9: Final verification and tests

**Context**  
Prevent regressions and document the new visual baseline.

**Acceptance Criteria**

- Widget test in `test/branding_test.dart` (or similar) asserts:
  - `MaterialApp.title == 'Ardor'`
- `flutter test` passes with zero failures.
- Manual checklist completed:
  1. App icon visible on Android home screen and iOS springboard.
  2. Cold-launch splash branded on both platforms.
  3. Light and dark themes readable on all screens.
  4. No "Gym Tracker" string anywhere in runtime UI.

**Verify**

```bash
flutter test
```

All tests pass. Manual checklist signed off by developer.

---

## Dependency Order

```
Task 1 ─┬──► Task 2 ──► Task 3 ──► Task 4 ──► Task 7 ──► Task 8 ──► Task 9
        │                                    ▲
        └──► Task 5 ──► Task 6 ──────────────┘
```

- Tasks 1–4 are sequential infrastructure.
- Task 5 (icon) depends on Task 2 (assets).
- Task 6 (splash) depends on Task 2 and ideally Task 5 (same asset).
- Task 7 depends on Task 4 (theme live) and Task 2 (assets).
- Task 8 depends on Task 1 (strings) and Task 7 (settings screen already styled).
- Task 9 is final integration.
