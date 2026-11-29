import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../models/admin_models.dart';
import '../models/generic_response.dart';
import 'api_client.dart';

class AdminService {
  final Dio _dio = ApiClient().dio;

  Future<GenericResponse<AdminResumen>> obtenerResumen() async {
    try {
      final response = await _dio.get(ApiConstants.adminResumen);
      return GenericResponse.fromJson(
        response.data,
        (datos) => AdminResumen.fromJson(Map<String, dynamic>.from(datos as Map)),
      );
    } on DioException catch (e) {
      return _errorResponse<AdminResumen>(e, "cargar el resumen administrativo");
    }
  }

  Future<GenericResponse<AdminPaginaUsuarios>> buscarUsuarios({
    String? busqueda,
    bool? activo,
    String? rol,
    bool? soloBloqueados,
    int pagina = 0,
    int tamano = 15,
  }) async {
    try {
      final response = await _dio.post(
        ApiConstants.adminUsuariosBuscar,
        data: {
          if (busqueda != null && busqueda.trim().isNotEmpty)
            'busqueda': busqueda.trim(),
          'activo': ?activo,
          if (rol != null && rol.trim().isNotEmpty) 'rol': rol.trim(),
          if (soloBloqueados == true) 'soloBloqueados': true,
          'pagina': pagina,
          'tamano': tamano,
        },
      );
      return GenericResponse.fromJson(
        response.data,
        (datos) => AdminPaginaUsuarios.fromJson(
          Map<String, dynamic>.from(datos as Map),
        ),
      );
    } on DioException catch (e) {
      return _errorResponse<AdminPaginaUsuarios>(
        e,
        "consultar la lista de usuarios",
      );
    }
  }

  Future<GenericResponse<AdminUsuarioItem>> cambiarEstadoUsuario({
    required String idCliente,
    required bool activo,
  }) async {
    try {
      final response = await _dio.patch(
        ApiConstants.adminUsuarioEstado(idCliente),
        data: {'activo': activo},
      );
      return GenericResponse.fromJson(
        response.data,
        (datos) => AdminUsuarioItem.fromJson(
          Map<String, dynamic>.from(datos as Map),
        ),
      );
    } on DioException catch (e) {
      return _errorResponse<AdminUsuarioItem>(
        e,
        activo ? "activar al usuario" : "desactivar al usuario",
      );
    }
  }

  Future<GenericResponse<AdminUsuarioItem>> cambiarRolUsuario({
    required String idCliente,
    required String rol,
  }) async {
    try {
      final response = await _dio.patch(
        ApiConstants.adminUsuarioRol(idCliente),
        data: {'rol': rol},
      );
      return GenericResponse.fromJson(
        response.data,
        (datos) => AdminUsuarioItem.fromJson(
          Map<String, dynamic>.from(datos as Map),
        ),
      );
    } on DioException catch (e) {
      return _errorResponse<AdminUsuarioItem>(
        e,
        "actualizar el rol del usuario",
      );
    }
  }

  Future<GenericResponse<AdminUsuarioItem>> desbloquearUsuario(
    String idCliente,
  ) async {
    try {
      final response = await _dio.post(
        ApiConstants.adminUsuarioDesbloquear(idCliente),
      );
      return GenericResponse.fromJson(
        response.data,
        (datos) => AdminUsuarioItem.fromJson(
          Map<String, dynamic>.from(datos as Map),
        ),
      );
    } on DioException catch (e) {
      return _errorResponse<AdminUsuarioItem>(
        e,
        "desbloquear al usuario",
      );
    }
  }

  Future<GenericResponse<AdminUsuarioItem>> forzarCierreSesion(
    String idCliente,
  ) async {
    try {
      final response = await _dio.post(
        ApiConstants.adminUsuarioCerrarSesion(idCliente),
      );
      return GenericResponse.fromJson(
        response.data,
        (datos) => AdminUsuarioItem.fromJson(
          Map<String, dynamic>.from(datos as Map),
        ),
      );
    } on DioException catch (e) {
      return _errorResponse<AdminUsuarioItem>(
        e,
        "cerrar la sesión del usuario",
      );
    }
  }

  Future<GenericResponse<AdminUsuarioItem>> reiniciarTotp(
    String idCliente,
  ) async {
    try {
      final response = await _dio.post(
        ApiConstants.adminUsuarioReiniciarTotp(idCliente),
      );
      return GenericResponse.fromJson(
        response.data,
        (datos) => AdminUsuarioItem.fromJson(
          Map<String, dynamic>.from(datos as Map),
        ),
      );
    } on DioException catch (e) {
      return _errorResponse<AdminUsuarioItem>(
        e,
        "reiniciar la app autenticadora del usuario",
      );
    }
  }

  Future<GenericResponse<Map<String, dynamic>>> abonarSaldo({
    required String numeroCuenta,
    required double monto,
    String? concepto,
  }) async {
    try {
      final response = await _dio.post(
        ApiConstants.adminCuentaAbonar,
        data: {
          'numeroCuenta': numeroCuenta.trim(),
          'monto': double.parse(monto.toStringAsFixed(2)),
          if (concepto != null && concepto.trim().isNotEmpty)
            'concepto': concepto.trim(),
        },
      );
      return GenericResponse.fromJson(
        response.data,
        (datos) => Map<String, dynamic>.from(datos as Map),
      );
    } on DioException catch (e) {
      return _errorResponse<Map<String, dynamic>>(
        e,
        "abonar saldo a la cuenta",
      );
    }
  }

  GenericResponse<T> _errorResponse<T>(DioException e, String accion) {
    final data = e.response?.data;
    return GenericResponse<T>(
      codigo: (data is Map && data['codigo'] is int)
          ? data['codigo'] as int
          : (e.response?.statusCode ?? 500),
      mensaje: ApiClient.mensajeAmigable(e, accion: accion),
      errores: (data is Map && data['errores'] is Map)
          ? Map<String, dynamic>.from(data['errores'] as Map)
          : null,
    );
  }
}
