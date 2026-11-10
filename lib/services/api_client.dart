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

  ApiClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 25),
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
          if (error.response?.statusCode == 401) {
            String mensaje = error.response?.data?['mensaje']?.toString() ??
                "Tu sesión ha expirado o fue cerrada desde otra plataforma.";
            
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
}
