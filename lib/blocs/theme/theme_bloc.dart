import 'package:flutter/material.dart' show ThemeData, ThemeMode, Brightness;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme.dart';
import 'theme_event.dart';
import 'theme_state.dart';

class ThemeBloc extends Bloc<ThemeEvent, ThemeState> {
  static const String _themeKey = 'theme_mode';

  ThemeBloc() : super(const ThemeState(mode: ThemeMode.system)) {
    on<LoadTheme>(_onLoadTheme);
    on<SetThemeMode>(_onSetThemeMode);
  }

  Future<void> _onLoadTheme(LoadTheme event, Emitter<ThemeState> emit) async {
    final prefs = await SharedPreferences.getInstance();
    final savedMode = prefs.getString(_themeKey);

    ThemeMode mode = ThemeMode.system;
    if (savedMode == 'light') {
      mode = ThemeMode.light;
    } else if (savedMode == 'dark') {
      mode = ThemeMode.dark;
    }

    emit(ThemeState(mode: mode));
  }

  Future<void> _onSetThemeMode(
    SetThemeMode event,
    Emitter<ThemeState> emit,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final modeString = switch (event.mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_themeKey, modeString);
    emit(ThemeState(mode: event.mode));
  }

  /// Helper to get ThemeData based on current ThemeMode
  static ThemeData getTheme(ThemeMode mode, Brightness platformBrightness) {
    return switch (mode) {
      ThemeMode.light => AppTheme.light,
      ThemeMode.dark => AppTheme.dark,
      ThemeMode.system =>
        platformBrightness == Brightness.dark ? AppTheme.dark : AppTheme.light,
    };
  }
}
