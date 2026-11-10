import 'package:flutter/foundation.dart';

class ApiConstants {
  // URLs por entorno
  static const String _webLocalUrl = "http://localhost:8080";
  static const String _androidEmulatorUrl = "http://10.0.2.2:8080";

  // URL de producción (Render)
  static const String productionUrl = "https://ambiente-proyecto-production.up.railway.app"; // O dominio Render

  // Servidor activo
  static String customUrl = "";

  static String get baseUrl {
    if (customUrl.isNotEmpty) {
      return customUrl;
    }
    if (kIsWeb) {
      return _webLocalUrl;
    }
    // En Android emulador se usa 10.0.2.2 para mapear al localhost de la máquina anfitriona
    if (defaultTargetPlatform == TargetPlatform.android) {
      return _androidEmulatorUrl;
    }
    return _webLocalUrl;
  }

  // Endpoints Autenticación y 2FA
  static const String login = "/auth/login";
  static const String verificar2fa = "/auth/2fa/verificar";
  static const String reenviar2fa = "/auth/2fa/reenviar";
  static const String logout = "/auth/logout";

  // Endpoints Catálogo y Productos
  static const String productos = "/productos";

  // Endpoints Cuentas y Saldo
  static const String cuentasBuscar = "/cuentas/buscar";
  static const String cuentaSaldo = "/cuentas/saldo";

  // Endpoints Transacciones y Pagos
  static const String pagoServicios = "/pagos/servicios";
  static const String pagoRecargas = "/pagos/recargas";
  static const String pagoHistorial = "/pagos/historial";
  static const String pagoConciliar = "/pagos/conciliar";
}
