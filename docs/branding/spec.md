# Branding Improvement Spec

## What

Unify and elevate Ardor's visual identity across the app, app stores, and launch experience. Replace generic Material defaults with a deliberate brand system: name, color, typography, iconography, and voice.

## Requirements

### 1. Name Consistency

- All user-facing strings must read **"Ardor"**, not "Gym Tracker".
- Locations to update:
  - `MaterialApp.title` in `main.dart`
  - `AppBar` title in `home_screen.dart`
  - Any `Text('Gym Tracker')` or `'Gym Tracker'` literals across the codebase
  - Notification titles in `notification_service.dart`
- App store names already read "Ardor" (AndroidManifest + Info.plist). Verify no other manifests need updating.

### 2. Brand Color Palette

Replace `Colors.deepPurple` seed with a custom fitness-oriented palette. Proposed direction (adjustable during design):

- **Primary**: `#E85D04` (vibrant orange — energy, intensity)
- **Secondary**: `#2B2D42` (deep navy — strength, night mode anchor)
- **Tertiary / Accent**: `#FAA307` (amber — highlights, PRs, streaks)
- **Semantic**:
  - Success: `#2A9D8F` (teal)
  - Error: `#E63946` (red)
  - Background dark: `#121212` (not pure black)

Implementation:

- Update `lib/theme.dart` `ColorScheme.fromSeed` → manual `ColorScheme` using the palette.
- Ensure light and dark variants both pass WCAG AA contrast.
- Expose brand colors as static constants on `AppTheme` for use in widgets (e.g., `AppTheme.brandPrimary`).

### 3. Typography

- Add `GoogleFonts` dependency (e.g., `google_fonts: ^6.x`) or bundle custom font files in `assets/fonts/`.
- Proposed pairing:
  - **Headings**: `Inter` or `Outfit` — bold, geometric, readable at small sizes.
  - **Body**: `Inter` — clean, high x-height.
- Update `ThemeData.textTheme` in `theme.dart` using `GoogleFonts.interTextTheme()` or manually mapped `TextTheme`.
- Ensure `appBarTheme.titleTextStyle` uses the heading font.

### 4. App Icon

- Generate adaptive Android icons and iOS app icons from a single source design.
- Proposed design direction: stylized flame / barbell fusion mark in primary orange on secondary navy background (or adaptive layers for Android).
- Tooling: `flutter_launcher_icons` dev dependency + `flutter_launcher_icons.yaml` config.
- Output must overwrite:
  - `android/app/src/main/res/mipmap-*/ic_launcher.png`
  - `ios/Runner/Assets.xcassets/AppIcon.appiconset/*`

### 5. Splash Screen

- Replace white/black default launch backgrounds with branded splash.
- Android:
  - Update `launch_background.xml` to center a vector/logo drawable.
  - Update `LaunchTheme`/`NormalTheme` to use brand background color.
- iOS:
  - Update `LaunchScreen.storyboard` to center a logo image.
  - Add logo image to `Assets.xcassets` or reference via `Images.xcassets`.
- Flutter native splash plugin (`flutter_native_splash`) is acceptable if it keeps maintenance simple; otherwise manual platform files.

### 6. In-App Brand Elements

- **Home header**: replace plain `AppBar` title with a small wordmark or bold "Ardor" logotype using heading font.
- **Empty states**: replace generic `Icons.fitness_center` grey icon with an on-brand illustration or themed icon in primary color + supportive copy.
  - Example copy: "No programs yet. Time to build the fire." instead of "No programs yet".
- **Loading states**: `CircularProgressIndicator` should use `ColorScheme.primary` (brand orange).
- **Active session status bar** (`session_status_bar.dart`): ensure it uses brand colors, not default green/grey.
- **Settings screen**: add an "About" section at the bottom with app name, version, and a small logo mark.

### 7. Voice & Copy

- Adopt a concise, motivational tone — direct and energetic without being cringe.
- Update key strings:
  - Empty program list: "No programs yet. Build your first routine."
  - Session finish: "Finish Workout?" → "Finish Session?"
  - Abandon dialog: "Your progress will be lost." → "Your progress will be lost. Keep going?"
- Centralize no more than 10–15 brand-critical strings in `lib/constants/strings.dart` to avoid drift.

### 8. Asset Structure

Create `assets/` directory tree:

```
assets/
  images/
    logo_mark.svg
    logo_wordmark.svg
  fonts/
    (if bundling manually)
```

Register in `pubspec.yaml` under `flutter:` section.

## Design

### Theme Architecture

```dart
// lib/theme.dart
class AppTheme {
  static const Color brandPrimary = Color(0xFFE85D04);
  static const Color brandSecondary = Color(0xFF2B2D42);
  static const Color brandAccent = Color(0xFFFAA307);

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme(
      brightness: Brightness.light,
      primary: brandPrimary,
      onPrimary: Colors.white,
      secondary: brandSecondary,
      onSecondary: Colors.white,
      // ... complete mapping
    ),
    textTheme: _textTheme,
    appBarTheme: _appBarTheme,
    // ...
  );
}
```

### Icon Generation Flow

1. Design source SVG (512×512).
2. Run `flutter pub run flutter_launcher_icons`.
3. Verify on Android emulator (adaptive icon round/square) and iOS Simulator.

### Splash Flow

1. Create `assets/images/logo_splash.png` (1024×1024, centered safe zone).
2. If using `flutter_native_splash`, define `flutter_native_splash.yaml` with brand background color and image.
3. Run generator; verify cold launch on both platforms.

## Testing Strategy

- **Widget tests**: verify `MaterialApp.title` equals `'Ardor'`.
- **Golden tests** (optional but recommended): capture `HomeScreen` empty state and `SettingsScreen` after branding to detect visual regressions.
- **Manual verification**:
  - Cold launch splash on Android (light + dark OS mode).
  - Cold launch splash on iOS.
  - App icon on home screen (both platforms).
  - Dark theme readability across all screens.

## Out of Scope

- Marketing website or social assets.
- In-app animations / Lottie intros.
- Full localization (strings file setup is fine, but no translations).
- Changing navigation structure or feature set.
- Rebuilding the app in a design tool (Figma) — only implementation spec.

## Assumptions

- We will use `flutter_launcher_icons` and optionally `flutter_native_splash` to reduce manual platform work.
- Google Fonts is acceptable for offline use (package caches fonts). If offline-first is critical, we bundle TTF/OTF files instead.
- Brand colors above are the starting proposal; final hex values may shift ±5% during implementation for accessibility tuning.
