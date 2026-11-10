import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../models/account_models.dart';
import '../models/generic_response.dart';
import 'api_client.dart';

class AccountService {
  final Dio _dio = ApiClient().dio;

  Future<GenericResponse<List<CuentaBancaria>>> obtenerCuentas() async {
    try {
      final response = await _dio.post(
        ApiConstants.cuentasBuscar,
        data: {
          'pagina': 0,
          'tamano': 10,
        },
      );

      final genResponse = GenericResponse.fromJson(response.data, (datos) {
        List<dynamic> elementos = [];
        if (datos is Map && datos['elementos'] != null) {
          elementos = datos['elementos'];
        } else if (datos is List) {
          elementos = datos;
        }
        return elementos.map((c) => CuentaBancaria.fromJson(c)).toList();
      });

      return genResponse;
    } on DioException catch (e) {
      return GenericResponse(
        codigo: e.response?.statusCode ?? 500,
        mensaje: e.response?.data?['mensaje']?.toString() ?? "Error al obtener cuentas: ${e.message}",
      );
    }
  }

  Future<GenericResponse<double>> obtenerSaldo(String numeroCuenta) async {
    try {
      final response = await _dio.post(
        ApiConstants.cuentaSaldo,
        data: {'numeroCuenta': numeroCuenta},
      );

      return GenericResponse.fromJson(response.data, (datos) {
        if (datos is Map && datos['saldo'] != null) {
          return (datos['saldo'] as num).toDouble();
        }
        return 0.0;
      });
    } on DioException catch (e) {
      return GenericResponse(
        codigo: e.response?.statusCode ?? 500,
        mensaje: e.response?.data?['mensaje']?.toString() ?? "Error al consultar saldo: ${e.message}",
      );
    }
  }
}
