import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StorageService {
  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const String _keyToken = "auth_jwt_token";
  static const String _keyCorreo = "auth_user_correo";
  static const String _keyPlataforma = "auth_user_plataforma";

  static Future<void> guardarToken(String token) async {
    await _storage.write(key: _keyToken, value: token);
  }

  static Future<String?> obtenerToken() async {
    return await _storage.read(key: _keyToken);
  }

  static Future<void> guardarCorreo(String correo) async {
    await _storage.write(key: _keyCorreo, value: correo);
  }

  static Future<String?> obtenerCorreo() async {
    return await _storage.read(key: _keyCorreo);
  }

  static Future<void> guardarPlataforma(String plataforma) async {
    await _storage.write(key: _keyPlataforma, value: plataforma);
  }

  static Future<String> obtenerPlataforma() async {
    return await _storage.read(key: _keyPlataforma) ?? "MOVIL";
  }

  static Future<void> limpiarSesion() async {
    await _storage.deleteAll();
  }
}
