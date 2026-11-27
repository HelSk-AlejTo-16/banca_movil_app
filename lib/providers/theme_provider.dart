import 'package:flutter/material.dart';
import '../services/storage_service.dart';

class ThemeProvider extends ChangeNotifier {
  bool _isDarkMode = true;

  bool get isDarkMode => _isDarkMode;
  ThemeMode get themeMode => _isDarkMode ? ThemeMode.dark : ThemeMode.light;

  Future<void> cargarPreferencia() async {
    final guardado = await StorageService.obtenerModoOscuro();
    if (guardado != null && guardado != _isDarkMode) {
      _isDarkMode = guardado;
      notifyListeners();
    }
  }

  Future<void> setDarkMode(bool isDark) async {
    if (_isDarkMode == isDark) return;
    _isDarkMode = isDark;
    notifyListeners();
    await StorageService.guardarModoOscuro(isDark);
  }

  Future<void> toggleTheme() async {
    await setDarkMode(!_isDarkMode);
  }
}
