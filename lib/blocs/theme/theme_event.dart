import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart' show ThemeMode;

abstract class ThemeEvent extends Equatable {
  const ThemeEvent();

  @override
  List<Object?> get props => [];
}

class LoadTheme extends ThemeEvent {
  const LoadTheme();
}

class SetThemeMode extends ThemeEvent {
  final ThemeMode mode;

  const SetThemeMode(this.mode);

  @override
  List<Object?> get props => [mode];
}
