// lib/providers/settings_provider.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.dark;
  bool _soundEnabled = true;
  bool _animationsEnabled = true;
  bool _showLegalMoves = true;
  bool _showLastMove = true;
  int _boardStyle = 0; // 0=classic, 1=wood, 2=marble, 3=green

  ThemeMode get themeMode => _themeMode;
  bool get soundEnabled => _soundEnabled;
  bool get animationsEnabled => _animationsEnabled;
  bool get showLegalMoves => _showLegalMoves;
  bool get showLastMove => _showLastMove;
  int get boardStyle => _boardStyle;

  SettingsProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _themeMode = ThemeMode.values[prefs.getInt('theme_mode') ?? 1];
    _soundEnabled = prefs.getBool('sound_enabled') ?? true;
    _animationsEnabled = prefs.getBool('animations_enabled') ?? true;
    _showLegalMoves = prefs.getBool('show_legal_moves') ?? true;
    _showLastMove = prefs.getBool('show_last_move') ?? true;
    _boardStyle = prefs.getInt('board_style') ?? 0;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('theme_mode', mode.index);
  }

  Future<void> toggleSound() async {
    _soundEnabled = !_soundEnabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sound_enabled', _soundEnabled);
  }

  Future<void> toggleAnimations() async {
    _animationsEnabled = !_animationsEnabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('animations_enabled', _animationsEnabled);
  }

  Future<void> toggleLegalMoves() async {
    _showLegalMoves = !_showLegalMoves;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('show_legal_moves', _showLegalMoves);
  }

  Future<void> toggleLastMove() async {
    _showLastMove = !_showLastMove;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('show_last_move', _showLastMove);
  }

  Future<void> setBoardStyle(int style) async {
    _boardStyle = style;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('board_style', style);
  }
}
