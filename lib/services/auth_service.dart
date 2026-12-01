import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../models/account_models.dart';
import '../models/auth_models.dart';
import '../models/generic_response.dart';
import 'api_client.dart';
import 'storage_service.dart';

class AuthService {
  final Dio _dio = ApiClient().dio;

  Future<GenericResponse<LoginResponse>> login(LoginRequest request) async {
    try {
      final response = await _dio.post(
        ApiConstants.login,
        data: request.toJson(),
      );

      return GenericResponse.fromJson(
        response.data,
        (datos) => LoginResponse.fromJson(datos),
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      return GenericResponse(
        codigo: (data is Map && data['codigo'] is int)
            ? data['codigo']
            : (e.response?.statusCode ?? 500),
        mensaje: ApiClient.mensajeAmigable(e, accion: "iniciar sesión"),
        datos: (data is Map && data['datos'] != null)
            ? LoginResponse.fromJson(data['datos'])
            : null,
        errores: (data is Map && data['errores'] is Map)
            ? Map<String, dynamic>.from(data['errores'])
            : null,
      );
    }
  }

  Future<GenericResponse<LoginResponse>> verificar2fa(Verificar2faRequest request) async {
    try {
      final response = await _dio.post(
        ApiConstants.verificar2fa,
        data: request.toJson(),
      );

      final genResponse = GenericResponse.fromJson(
        response.data,
        (datos) => LoginResponse.fromJson(datos),
      );

      if (genResponse.isSuccess && genResponse.datos?.token != null) {
        await StorageService.guardarToken(genResponse.datos!.token!);
      }

      return genResponse;
    } on DioException catch (e) {
      final data = e.response?.data;
      return GenericResponse(
        codigo: (data is Map && data['codigo'] is int)
            ? data['codigo']
            : (e.response?.statusCode ?? 500),
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "verificar tu código de seguridad",
        ),
        errores: (data is Map && data['errores'] is Map)
            ? Map<String, dynamic>.from(data['errores'])
            : null,
      );
    }
  }

  Future<GenericResponse<LoginResponse>> reenviar2fa(Reenviar2faRequest request) async {
    try {
      final response = await _dio.post(
        ApiConstants.reenviar2fa,
        data: request.toJson(),
      );

      return GenericResponse.fromJson(
        response.data,
        (datos) => LoginResponse.fromJson(datos),
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      return GenericResponse(
        codigo: (data is Map && data['codigo'] is int)
            ? data['codigo']
            : (e.response?.statusCode ?? 500),
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "reenviar el código de seguridad",
        ),
      );
    }
  }

  Future<void> logout() async {
    try {
      await _dio.post(ApiConstants.logout);
    } catch (_) {
      // Ignorar fallas de red al cerrar sesión
    } finally {
      await StorageService.limpiarSesion();
    }
  }

  Future<GenericResponse<Map<String, dynamic>>> verificarDisponibilidadRegistro({
    String? correo,
    String? curp,
    String? rfc,
  }) async {
    final payload = <String, dynamic>{};
    if (correo != null && correo.trim().isNotEmpty) {
      payload['correo'] = correo.trim();
    }
    if (curp != null && curp.trim().isNotEmpty) {
      payload['curp'] = curp.trim();
    }
    if (rfc != null && rfc.trim().isNotEmpty) {
      payload['rfc'] = rfc.trim();
    }

    try {
      final response = await _dio.post(
        ApiConstants.clienteDisponibilidad,
        data: payload,
      );

      return GenericResponse.fromJson(
        response.data,
        (datos) => datos is Map ? Map<String, dynamic>.from(datos) : <String, dynamic>{},
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      return GenericResponse(
        codigo: (data is Map && data['codigo'] is int)
            ? data['codigo']
            : (e.response?.statusCode ?? 500),
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "verificar disponibilidad de registro",
        ),
      );
    }
  }

  Future<GenericResponse<Map<String, dynamic>>> registrarCliente(Map<String, dynamic> requestData) async {
    try {
      final response = await _dio.post(
        ApiConstants.clientes,
        data: requestData,
      );

      return GenericResponse.fromJson(
        response.data,
        (datos) => datos is Map ? Map<String, dynamic>.from(datos) : <String, dynamic>{},
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      return GenericResponse(
        codigo: (data is Map && data['codigo'] is int)
            ? data['codigo']
            : (e.response?.statusCode ?? 500),
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "crear tu cuenta bancaria",
        ),
        errores: (data is Map && data['errores'] is Map)
            ? Map<String, dynamic>.from(data['errores'])
            : null,
      );
    }
  }

  Future<GenericResponse<ClientePerfil>> obtenerMiPerfil() async {
    try {
      final response = await _dio.get(ApiConstants.clienteMe);
      return GenericResponse.fromJson(
        response.data,
        (datos) => ClientePerfil.fromJson(Map<String, dynamic>.from(datos as Map)),
      );
    } on DioException catch (e) {
      return GenericResponse(
        codigo: e.response?.statusCode ?? 500,
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "cargar la información de tu perfil",
        ),
      );
    }
  }

  Future<GenericResponse<ClientePerfil>> actualizarMiPerfil(Map<String, dynamic> requestData) async {
    try {
      final response = await _dio.put(
        ApiConstants.clienteMe,
        data: requestData,
      );
      return GenericResponse.fromJson(
        response.data,
        (datos) => ClientePerfil.fromJson(Map<String, dynamic>.from(datos as Map)),
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      return GenericResponse(
        codigo: e.response?.statusCode ?? 500,
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "guardar los cambios de tu perfil",
        ),
        errores: (data is Map && data['errores'] is Map)
            ? Map<String, dynamic>.from(data['errores'])
            : null,
      );
    }
  }

  Future<GenericResponse<void>> actualizarPassword({
    required String passwordActual,
    required String passwordNueva,
  }) async {
    try {
      final response = await _dio.put(
        ApiConstants.usuarioPassword,
        data: {
          'passwordActual': passwordActual,
          'passwordNueva': passwordNueva,
        },
      );
      return GenericResponse.fromJson(response.data, (_) {});
    } on DioException catch (e) {
      return GenericResponse(
        codigo: e.response?.statusCode ?? 500,
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "actualizar tu contraseña",
        ),
      );
    }
  }

  Future<GenericResponse<TotpSetupData>> iniciarReconfiguracionTotp(
    String passwordActual,
  ) async {
    try {
      final response = await _dio.post(
        ApiConstants.usuarioTotpIniciar,
        data: {'passwordActual': passwordActual},
      );
      return GenericResponse.fromJson(
        response.data,
        (datos) => TotpSetupData.fromJson(Map<String, dynamic>.from(datos as Map)),
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      return GenericResponse(
        codigo: (data is Map && data['codigo'] is int)
            ? data['codigo'] as int
            : (e.response?.statusCode ?? 500),
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "generar la clave de la app autenticadora",
        ),
      );
    }
  }

  Future<GenericResponse<Map<String, dynamic>>> confirmarReconfiguracionTotp(
    String codigoTotp,
  ) async {
    try {
      final response = await _dio.post(
        ApiConstants.usuarioTotpConfirmar,
        data: {'codigoTotp': codigoTotp.trim()},
      );
      return GenericResponse.fromJson(
        response.data,
        (datos) => Map<String, dynamic>.from(datos as Map),
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      return GenericResponse(
        codigo: (data is Map && data['codigo'] is int)
            ? data['codigo'] as int
            : (e.response?.statusCode ?? 500),
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "confirmar el código de la app autenticadora",
        ),
      );
    }
  }

  Future<GenericResponse<void>> solicitarCodigoRecuperacion(String correo) async {
    try {
      final response = await _dio.post(
        ApiConstants.solicitarCodigoPassword,
        data: {'correo': correo.trim()},
      );
      return GenericResponse.fromJson(response.data, (_) {});
    } on DioException catch (e) {
      final data = e.response?.data;
      return GenericResponse(
        codigo: (data is Map && data['codigo'] is int)
            ? data['codigo']
            : (e.response?.statusCode ?? 500),
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "enviar el código de recuperación",
        ),
        errores: (data is Map && data['errores'] is Map)
            ? Map<String, dynamic>.from(data['errores'])
            : null,
      );
    }
  }

  Future<GenericResponse<void>> restablecerPasswordConCodigo({
    required String correo,
    required String codigoOtp,
    required String passwordNueva,
  }) async {
    try {
      final response = await _dio.post(
        ApiConstants.restablecerPassword,
        data: {
          'correo': correo.trim(),
          'codigoOtp': codigoOtp.trim(),
          'passwordNueva': passwordNueva,
        },
      );
      return GenericResponse.fromJson(response.data, (_) {});
    } on DioException catch (e) {
      final data = e.response?.data;
      return GenericResponse(
        codigo: (data is Map && data['codigo'] is int)
            ? data['codigo']
            : (e.response?.statusCode ?? 500),
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "restablecer tu contraseña",
        ),
        errores: (data is Map && data['errores'] is Map)
            ? Map<String, dynamic>.from(data['errores'])
            : null,
      );
    }
  }

  Future<GenericResponse<Map<String, dynamic>>> obtenerMiUsuario() async {
    try {
      final response = await _dio.get(ApiConstants.usuarioMe);
      return GenericResponse.fromJson(
        response.data,
        (datos) => Map<String, dynamic>.from(datos as Map),
      );
    } on DioException catch (e) {
      return GenericResponse(
        codigo: e.response?.statusCode ?? 500,
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "consultar tu usuario",
        ),
      );
    }
  }

  Future<GenericResponse<Map<String, dynamic>>> actualizarMetodo2faPreferido(
    String metodo2fa,
  ) async {
    try {
      final response = await _dio.put(
        ApiConstants.usuarioMetodo2fa,
        data: {'metodo2fa': metodo2fa},
      );
      return GenericResponse.fromJson(
        response.data,
        (datos) => Map<String, dynamic>.from(datos as Map),
      );
    } on DioException catch (e) {
      return GenericResponse(
        codigo: e.response?.statusCode ?? 500,
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "actualizar tu método de verificación",
        ),
      );
    }
  }

  Future<GenericResponse<void>> desactivarMiCuenta() async {
    try {
      final response = await _dio.delete(ApiConstants.clienteMe);
      await StorageService.limpiarSesion();
      return GenericResponse.fromJson(response.data, (_) {});
    } on DioException catch (e) {
      return GenericResponse(
        codigo: e.response?.statusCode ?? 500,
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "desactivar tu cuenta",
        ),
      );
    }
  }
}
