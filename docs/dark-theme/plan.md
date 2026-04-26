# Dark Theme Plan

## Task 1: Dependency + Dark theme

**Context:** Add SharedPreferences dependency, add dark theme getter to theme.dart

**Acceptance Criteria:**

- `flutter pub get` succeeds with new dependency
- `AppTheme.dark` returns valid ThemeData with `Brightness.dark`
- Light theme unchanged

**Verify:** `flutter analyze` passes

---

## Task 2: ThemeBloc

**Context:** Create ThemeBloc with persistence (event, state, bloc files)

**Acceptance Criteria:**

- `ThemeMode` enum: `light`, `dark`, `system`
- `LoadTheme` event loads from SharedPreferences, defaults to `system`
- `SetThemeMode(ThemeMode)` event saves to SharedPreferences
- Bloc exported from `blocs.dart`

**Verify:** `flutter test` passes (if bloc tests exist)

---

## Task 3: Wire ThemeBloc into main.dart

**Context:** Integrate ThemeBloc with MaterialApp, apply theme via BlocBuilder

**Acceptance Criteria:**

- App loads with last saved theme (or system default on first launch)
- Switching theme updates all widgets immediately
- SessionStatusBar overlay renders correctly in both themes

**Verify:** Manual — toggle theme in debug, app updates without restart

---

## Task 4: Settings screen + navigation

**Context:** Create settings screen with SegmentedButton, add route and home button

**Acceptance Criteria:**

- Settings screen accessible via gear icon in home AppBar
- SegmentedButton shows current theme, selecting updates immediately
- Theme persists after app restart
- Route: `/settings`, screen: `SettingsScreen`

**Verify:**

1. Open settings → SegmentedButton visible with correct selection
2. Select different theme → UI updates instantly
3. Close app, reopen → same theme applied

---

## Dependency Order

```
Task 1 → Task 2 → Task 3 → Task 4
```

Tasks 1-3 produce runnable app with no settings UI. Task 4 completes the feature.
