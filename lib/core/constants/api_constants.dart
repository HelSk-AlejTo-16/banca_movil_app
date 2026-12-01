import 'package:flutter/foundation.dart';

class ApiConstants {
  // URL de producción (Render + Supabase)
  static const String productionUrl = "https://app-gesto-pagos.onrender.com";

  // Servidor activo (permite override en pruebas si fuese necesario)
  static String customUrl = "";

  static String get baseUrl {
    if (customUrl.isNotEmpty) {
      return customUrl;
    }
    return productionUrl;
  }

  static bool get esEscritorio =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.linux);

  static bool get esMovil =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static String get plataformaDetectada {
    if (kIsWeb) return "WEB";
    if (esEscritorio) return "ESCRITORIO";
    return "MOVIL";
  }

  static String get etiquetaPlataformaDetectada {
    if (kIsWeb) return "Web (PWA)";
    if (esEscritorio) {
      switch (defaultTargetPlatform) {
        case TargetPlatform.windows:
          return "Escritorio (Windows)";
        case TargetPlatform.macOS:
          return "Escritorio (macOS)";
        case TargetPlatform.linux:
          return "Escritorio (Linux)";
        default:
          return "Escritorio";
      }
    }
    return "Móvil (App)";
  }

  // Endpoints Autenticación y 2FA
  static const String login = "/auth/login";
  static const String verificar2fa = "/auth/2fa/verificar";
  static const String reenviar2fa = "/auth/2fa/reenviar";
  static const String solicitarCodigoPassword = "/auth/password/solicitar-codigo";
  static const String restablecerPassword = "/auth/password/restablecer";
  static const String logout = "/auth/logout";
  static const String clientes = "/clientes";
  static const String clienteDisponibilidad = "/clientes/disponibilidad";
  static const String clienteMe = "/clientes/me";
  static const String usuarioMe = "/usuarios/me";
  static const String usuarioMetodo2fa = "/usuarios/me/metodo-2fa";
  static const String usuarioPassword = "/usuarios/me/password";
  static const String usuarioTotpIniciar = "/usuarios/me/totp/iniciar";
  static const String usuarioTotpConfirmar = "/usuarios/me/totp/confirmar";

  // Endpoints Catálogos Dinámicos y Logos
  static const String catalogoOcupaciones = "/catalogos/ocupaciones";
  static const String catalogoNacionalidades = "/catalogos/nacionalidades";
  static const String getServiceLogo = "/productos/getServiceLogo";

  // Endpoints Catálogo y Productos
  static const String productos = "/productos";
  static const String productosBuscar = "/productos/buscar";
  static const String serviciosBuscar = "/productos/servicios/buscar";

  // Endpoints Cuentas y Saldo
  static const String cuentasBuscar = "/cuentas/buscar";
  static const String cuentaSaldo = "/cuentas/saldo";
  static const String cuentaDepositar = "/cuentas/depositar";

  // Endpoints Transacciones y Pagos
  static const String pagoServicios = "/pagos/servicios";
  static const String pagoRecargas = "/pagos/recargas";
  static const String pagoHistorial = "/pagos/historial";
  static const String pagoConciliar = "/pagos/conciliar";

  // Endpoints Administración (ROLE_ADMIN)
  static const String adminResumen = "/admin/resumen";
  static const String adminUsuariosBuscar = "/admin/usuarios/buscar";
  static String adminUsuarioEstado(String idCliente) =>
      "/admin/usuarios/$idCliente/estado";
  static String adminUsuarioRol(String idCliente) =>
      "/admin/usuarios/$idCliente/rol";
  static String adminUsuarioDesbloquear(String idCliente) =>
      "/admin/usuarios/$idCliente/desbloquear";
  static String adminUsuarioCerrarSesion(String idCliente) =>
      "/admin/usuarios/$idCliente/cerrar-sesion";
  static String adminUsuarioReiniciarTotp(String idCliente) =>
      "/admin/usuarios/$idCliente/reiniciar-totp";
  static const String adminCuentaAbonar = "/admin/cuentas/abonar";
}
