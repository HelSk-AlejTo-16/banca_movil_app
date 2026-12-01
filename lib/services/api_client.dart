import 'dart:async';
import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import 'storage_service.dart';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  late final Dio dio;

  // Stream para notificar cuando el servidor expulsa la sesión (HTTP 401 por nueva sesión en otra plataforma)
  final StreamController<String> _sessionExpiredController = StreamController<String>.broadcast();
  Stream<String> get onSessionExpired => _sessionExpiredController.stream;

  // Stream para registrar automáticamente fallos HTTP o de red en el Historial de Errores
  final StreamController<Map<String, dynamic>> _apiErrorController =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get onApiError => _apiErrorController.stream;

  ApiClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 35),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Inyectar base URL dinámica (por si cambió en runtime)
          options.baseUrl = ApiConstants.baseUrl;

          // Inyectar Bearer Token si existe
          String? token = await StorageService.obtenerToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException error, handler) async {
          final status = error.response?.statusCode;
          final data = error.response?.data;
          final String mensajeAmigableError = mensajeAmigable(error);
          final String endpoint = error.requestOptions.path;
          final String detalleTecnico = [
            if (error.requestOptions.method.isNotEmpty) error.requestOptions.method,
            if (endpoint.isNotEmpty) endpoint,
            if (status != null) 'HTTP $status',
            if (data is Map && data['mensaje'] != null) data['mensaje'].toString(),
          ].join(' • ');

          _apiErrorController.add({
            'origen': endpoint.isNotEmpty ? endpoint : 'Banca Digital',
            'titulo': status == 401
                ? 'Sesión cerrada'
                : (esFalloDeRedOTimeout(error)
                    ? 'Error de Red o Tiempo de Espera'
                    : 'Aviso del servicio'),
            'mensajeUsuario': status == 401
                ? _mensajeSesionCerrada(data)
                : mensajeAmigableError,
            'detalleTecnico': detalleTecnico,
            'codigoHttp': status ?? 0,
            'fecha': DateTime.now().toIso8601String(),
          });

          if (status == 401) {
            final String mensaje = _mensajeSesionCerrada(data);

            // Si no estamos en el endpoint de login o 2FA, notificar cierre de sesión
            if (!error.requestOptions.path.contains("/auth/login") &&
                !error.requestOptions.path.contains("/auth/2fa")) {
              await StorageService.limpiarSesion();
              _sessionExpiredController.add(mensaje);
            }
          }
          return handler.next(error);
        },
      ),
    );
  }

  /// Convierte nombres técnicos de campos de validación en etiquetas legibles para el usuario.
  static String etiquetaCampoAmigable(String campo) {
    final clave = campo.contains('.') ? campo.split('.').last : campo;
    const etiquetas = <String, String>{
      'nombre': 'Nombre',
      'segundoNombre': 'Segundo nombre',
      'apellidoPaterno': 'Apellido paterno',
      'apellidoMaterno': 'Apellido materno',
      'fechaNacimiento': 'Fecha de nacimiento',
      'sexo': 'Sexo',
      'estadoCivil': 'Estado civil',
      'curp': 'CURP',
      'rfc': 'RFC',
      'nacionalidad': 'Nacionalidad',
      'correo': 'Correo electrónico',
      'password': 'Contraseña',
      'passwordActual': 'Contraseña actual',
      'passwordNueva': 'Nueva contraseña',
      'telefonoMovil': 'Teléfono móvil',
      'telefonoAlternativo': 'Teléfono alternativo',
      'calle': 'Calle',
      'numeroExterior': 'Número exterior',
      'numeroInterior': 'Número interior',
      'colonia': 'Colonia',
      'municipio': 'Municipio / Alcaldía',
      'estado': 'Estado',
      'codigoPostal': 'Código postal',
      'pais': 'País',
      'ingresoMensual': 'Ingreso mensual',
      'ocupacion': 'Ocupación',
      'numeroCuenta': 'Número de cuenta',
      'monto': 'Monto',
      'referencia': 'Referencia',
      'telefono': 'Teléfono',
      'pinAutorizacion': 'Contraseña de autorización',
    };
    return etiquetas[clave] ?? clave;
  }

  /// Indica si una excepción de Dio corresponde a pérdida de internet o timeout sin respuesta HTTP.
  static bool esFalloDeRedOTimeout(DioException e) {
    return e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        ((e.type == DioExceptionType.connectionError ||
                e.type == DioExceptionType.unknown) &&
            e.response == null);
  }

  /// Traduce excepciones de Dio (CORS, servidor apagado, timeouts, HTTP) en mensajes amigables.
  static String mensajeAmigable(
    DioException e, {
    String accion = "procesar tu solicitud",
  }) {
    final data = e.response?.data;
    if (data is Map) {
      final mensajeCrudo = data['mensaje']?.toString().trim();
      final errores = data['errores'];
      String? mensajeBackend;

      if (mensajeCrudo != null &&
          mensajeCrudo.isNotEmpty &&
          (mensajeCrudo.toLowerCase().contains('gestopago') ||
              !_pareceTrazaTecnica(mensajeCrudo))) {
        mensajeBackend = mensajeCrudo;
      }

      if (errores is Map && errores.isNotEmpty) {
        final detalles = errores.entries
            .map((entry) => "• ${etiquetaCampoAmigable(entry.key.toString())}: ${entry.value}")
            .join("\n");
        final encabezado = mensajeBackend ?? "Por favor revisa los siguientes datos:";
        return "$encabezado\n$detalles";
      }

      if (mensajeBackend != null) {
        return mensajeBackend;
      }
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return "El servidor bancario está tardando más de lo habitual en responder. Por favor, intenta nuevamente en unos momentos.";
    }
    if ((e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.unknown) &&
        e.response == null) {
      return "No pudimos conectarnos con el servidor bancario en este momento. Verifica tu conexión a internet o intenta más tarde.";
    }
    if (e.type == DioExceptionType.badCertificate) {
      return "No fue posible verificar una conexión segura con el banco. Por favor, intenta más tarde.";
    }
    if (e.type == DioExceptionType.cancel) {
      return "La operación fue cancelada.";
    }

    final statusCode = e.response?.statusCode;
    if (statusCode == null) {
      return "No pudimos conectarnos con el servidor bancario en este momento. Verifica tu conexión a internet o intenta más tarde.";
    }
    if (statusCode == 401) {
      return "Se cerró tu sesión. Por favor, vuelve a iniciar sesión.";
    }
    if (statusCode == 403) {
      return "No tienes permisos para realizar esta operación.";
    }
    if (statusCode == 404) {
      return "El servicio solicitado no se encuentra disponible en este momento.";
    }
    if (statusCode >= 500) {
      return "El servicio bancario presenta una intermitencia temporal. Por favor, intenta de nuevo en unos minutos.";
    }

    return "No fue posible $accion en este momento. Por favor, intenta nuevamente.";
  }

  static String _mensajeSesionCerrada(dynamic data) {
    final crudo = (data is Map ? data['mensaje']?.toString() : null) ?? '';
    final lower = crudo.toLowerCase();
    if (lower.contains('otra plataforma') || lower.contains('otro dispositivo')) {
      return "Se cerró tu sesión porque se inició sesión en otro dispositivo.";
    }
    return "Se cerró tu sesión. Por favor, vuelve a iniciar sesión.";
  }

  static bool _pareceTrazaTecnica(String texto) {
    final lower = texto.toLowerCase();
    return lower.contains('xmlhttprequest') ||
        lower.contains('socketexception') ||
        lower.contains('dioexception') ||
        lower.contains('clientexception') ||
        lower.contains('connection refused') ||
        lower.contains('stacktrace') ||
        lower.contains('jwt') ||
        lower.contains('token') ||
        lower.contains('bcrypt') ||
        lower.contains('utf-8') ||
        lower.contains('ticket');
  }
}
