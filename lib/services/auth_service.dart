import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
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
      if (e.response?.data != null) {
        return GenericResponse.fromJson(
          e.response!.data,
          (datos) => LoginResponse.fromJson(datos),
        );
      }
      return GenericResponse(
        codigo: 500,
        mensaje: "Error de conexión con el servidor bancario: ${e.message}",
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

      // Si el login fue exitoso, persistir el token
      if (genResponse.isSuccess && genResponse.datos?.token != null) {
        await StorageService.guardarToken(genResponse.datos!.token!);
      }

      return genResponse;
    } on DioException catch (e) {
      if (e.response?.data != null) {
        return GenericResponse.fromJson(e.response!.data, null);
      }
      return GenericResponse(
        codigo: 500,
        mensaje: "Error de verificación 2FA: ${e.message}",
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
      if (e.response?.data != null) {
        return GenericResponse.fromJson(e.response!.data, null);
      }
      return GenericResponse(
        codigo: 500,
        mensaje: "Error al reenviar código 2FA: ${e.message}",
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
}
