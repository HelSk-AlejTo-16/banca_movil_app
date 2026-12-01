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
  static const String _keyBiometricEnabled = "auth_biometric_enabled";
  static const String _keyBiometricEmail = "auth_biometric_email";
  static const String _keyBiometricSecret = "auth_biometric_secret";
  static const String _keyMetodo2faPreferido = "auth_metodo_2fa_preferido";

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

  static Future<void> guardarConfiguracionBiometrica({
    required String correo,
    required String password,
  }) async {
    await _write(_keyBiometricEnabled, 'true');
    await _write(_keyBiometricEmail, correo.trim().toLowerCase());
    await _write(_keyBiometricSecret, password);
  }

  static Future<bool> esBiometriaHabilitada() async {
    final val = await _read(_keyBiometricEnabled);
    return val == 'true';
  }

  static Future<({String correo, String password})?> obtenerCredencialesBiometricas() async {
    final habilitada = await esBiometriaHabilitada();
    if (!habilitada) return null;
    final correo = (await _read(_keyBiometricEmail))?.trim() ?? '';
    final password = (await _read(_keyBiometricSecret)) ?? '';
    if (correo.isEmpty || password.isEmpty) return null;
    return (correo: correo, password: password);
  }

  static Future<void> actualizarSecretBiometricoSiCoincide({
    required String correo,
    required String passwordNueva,
  }) async {
    final creds = await obtenerCredencialesBiometricas();
    if (creds == null) return;
    if (creds.correo.toLowerCase() == correo.trim().toLowerCase()) {
      await _write(_keyBiometricSecret, passwordNueva);
    }
  }

  static Future<void> actualizarCorreoBiometricoSiCoincide({
    required String correoAnterior,
    required String correoNuevo,
  }) async {
    final creds = await obtenerCredencialesBiometricas();
    if (creds == null) return;
    if (creds.correo.toLowerCase() == correoAnterior.trim().toLowerCase()) {
      await _write(_keyBiometricEmail, correoNuevo.trim().toLowerCase());
    }
  }

  static Future<void> desactivarBiometria() async {
    _fallbackMemory.remove(_keyBiometricEnabled);
    _fallbackMemory.remove(_keyBiometricEmail);
    _fallbackMemory.remove(_keyBiometricSecret);
    try {
      await _storage.delete(key: _keyBiometricEnabled);
      await _storage.delete(key: _keyBiometricEmail);
      await _storage.delete(key: _keyBiometricSecret);
    } catch (_) {
      // Ignorar fallos de backend de almacenamiento al desactivar biometría
    }
  }

  static Future<void> guardarMetodo2faPreferido(String metodo) async {
    final normalizado = metodo.trim().toUpperCase() == 'EMAIL' ? 'EMAIL' : 'TOTP';
    await _write(_keyMetodo2faPreferido, normalizado);
  }

  static Future<String> obtenerMetodo2faPreferido() async {
    final val = (await _read(_keyMetodo2faPreferido))?.trim().toUpperCase();
    return val == 'EMAIL' ? 'EMAIL' : 'TOTP';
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
