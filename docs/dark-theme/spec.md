# Dark Theme

## What

Add dark theme option to gym tracker, persisted across sessions.

## Requirements

1. Dark theme toggle accessible from app settings
2. Theme preference persisted in SharedPreferences
3. Smooth transition when switching themes
4. Dark theme uses same color seed (deepPurple) with `Brightness.dark`
5. Both themes use Material 3 design system

## Design

- Add `ThemeBloc` to manage theme state
- Store theme mode in SharedPreferences (`theme_mode`: "light" | "dark" | "system")
- Settings screen with `SegmentedButton<ThemeMode>`: Light / Dark / System
- Default on first launch: `ThemeMode.system`
- Theme persisted on change, loaded on app startup
- Wrap `MaterialApp.router` in `BlocBuilder<ThemeBloc, ThemeState>` to react to theme changes
- Material 3 handles contrast automatically via seed-based ColorScheme

### File changes

| File                               | Change                                                             |
| ---------------------------------- | ------------------------------------------------------------------ |
| `lib/theme.dart`                   | Add `dark` getter                                                  |
| `lib/blocs/theme/theme_bloc.dart`  | New bloc for theme management                                      |
| `lib/blocs/theme/theme_event.dart` | Events: `ToggleTheme`, `LoadTheme`                                 |
| `lib/blocs/theme/theme_state.dart` | State: `ThemeMode` enum                                            |
| `lib/blocs/blocs.dart`             | Export `ThemeBloc`                                                 |
| `lib/main.dart`                    | Wrap app with `ThemeBloc`, use `BlocBuilder` for MaterialApp theme |
| `lib/screens/settings_screen.dart` | New settings screen with SegmentedButton theme picker              |
| `lib/screens/screens.dart`         | Export `SettingsScreen`                                            |
| `lib/router.dart`                  | Add `/settings` route                                              |
| `lib/screens/home_screen.dart`     | Add settings IconButton to AppBar actions                          |
| `pubspec.yaml`                     | Add `shared_preferences` dependency                                |

## Testing Strategy

- Verify theme persists after app restart
- Verify all screens render correctly in dark mode
- Verify system theme auto-switches correctly
- Verify settings screen accessible from home AppBar

## Out of Scope

- Custom color schemes beyond seed color adjustment
- Per-screen theme preferences
- Theme animations beyond Material default transitions
