import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/constants/api_constants.dart';

class StorageService {
  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static final Map<String, String> _fallbackMemory = {};

  static const String _keyToken = "auth_jwt_token";
  static const String _keyCorreo = "auth_user_correo";
  static const String _keyPlataforma = "auth_user_plataforma";
  static const String _keyRol = "auth_user_rol";
  static const String _keyThemeMode = "app_theme_mode";
  static const String _keyOcultarSaldo = "app_ocultar_saldo";
  static const String _keyNotificaciones = "app_notifications_json";
  static const String _keyHistorialErrores = "app_error_history_json";

  static Future<void> _write(String key, String value) async {
    _fallbackMemory[key] = value;
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {
      // Respaldo en memoria ante entornos de escritorio o pruebas sin keyring
    }
  }

  static Future<String?> _read(String key) async {
    try {
      final value = await _storage.read(key: key);
      if (value != null) {
        _fallbackMemory[key] = value;
        return value;
      }
    } catch (_) {
      // Fallback a memoria si falla el almacenamiento seguro del sistema
    }
    return _fallbackMemory[key];
  }

  static Future<void> guardarToken(String token) async {
    await _write(_keyToken, token);
  }

  static Future<String?> obtenerToken() async {
    return await _read(_keyToken);
  }

  static Future<void> guardarCorreo(String correo) async {
    await _write(_keyCorreo, correo);
  }

  static Future<String?> obtenerCorreo() async {
    return await _read(_keyCorreo);
  }

  static Future<void> guardarPlataforma(String plataforma) async {
    await _write(_keyPlataforma, plataforma);
  }

  static Future<String> obtenerPlataforma() async {
    return await _read(_keyPlataforma) ?? ApiConstants.plataformaDetectada;
  }

  static Future<void> guardarRol(String rol) async {
    await _write(_keyRol, rol);
  }

  static Future<String?> obtenerRol() async {
    return await _read(_keyRol);
  }

  static Future<void> guardarModoOscuro(bool isDark) async {
    await _write(_keyThemeMode, isDark ? 'dark' : 'light');
  }

  static Future<bool?> obtenerModoOscuro() async {
    final val = await _read(_keyThemeMode);
    if (val == 'dark') return true;
    if (val == 'light') return false;
    return null;
  }

  static Future<void> guardarOcultarSaldo(bool ocultar) async {
    await _write(_keyOcultarSaldo, ocultar ? 'true' : 'false');
  }

  static Future<bool> obtenerOcultarSaldo() async {
    final val = await _read(_keyOcultarSaldo);
    return val == 'true';
  }

  static Future<void> guardarNotificacionesJson(String jsonStr) async {
    await _write(_keyNotificaciones, jsonStr);
  }

  static Future<String?> obtenerNotificacionesJson() async {
    return await _read(_keyNotificaciones);
  }

  static Future<void> guardarHistorialErroresJson(String jsonStr) async {
    await _write(_keyHistorialErrores, jsonStr);
  }

  static Future<String?> obtenerHistorialErroresJson() async {
    return await _read(_keyHistorialErrores);
  }

  static Future<void> limpiarSesion() async {
    _fallbackMemory.remove(_keyToken);
    _fallbackMemory.remove(_keyCorreo);
    _fallbackMemory.remove(_keyPlataforma);
    _fallbackMemory.remove(_keyRol);
    try {
      await _storage.delete(key: _keyToken);
      await _storage.delete(key: _keyCorreo);
      await _storage.delete(key: _keyPlataforma);
      await _storage.delete(key: _keyRol);
    } catch (_) {
      // Ignorar fallos de backend de almacenamiento al limpiar sesión
    }
  }
}
