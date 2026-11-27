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
        if (datos is Map) {
          final raw = datos['contenido'] ?? datos['elementos'];
          if (raw is List) {
            elementos = raw;
          }
        } else if (datos is List) {
          elementos = datos;
        }
        return elementos
            .whereType<Map>()
            .map((c) => CuentaBancaria.fromJson(Map<String, dynamic>.from(c)))
            .toList();
      });

      return genResponse;
    } on DioException catch (e) {
      return GenericResponse(
        codigo: e.response?.statusCode ?? 500,
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "consultar tus cuentas bancarias",
        ),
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
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "consultar tu saldo disponible",
        ),
      );
    }
  }

  Future<GenericResponse<double>> depositar({
    required String numeroCuenta,
    required double monto,
    String? concepto,
    String? claveIdempotencia,
  }) async {
    try {
      final response = await _dio.post(
        ApiConstants.cuentaDepositar,
        data: {
          'numeroCuenta': numeroCuenta,
          'monto': monto,
          if (concepto != null && concepto.trim().isNotEmpty) 'concepto': concepto.trim(),
        },
        options: (claveIdempotencia != null && claveIdempotencia.trim().isNotEmpty)
            ? Options(headers: {'Idempotency-Key': claveIdempotencia.trim()})
            : null,
      );

      return GenericResponse.fromJson(response.data, (datos) {
        if (datos is Map && datos['saldo'] != null) {
          return (datos['saldo'] is num)
              ? (datos['saldo'] as num).toDouble()
              : double.tryParse(datos['saldo'].toString()) ?? 0.0;
        }
        return 0.0;
      });
    } on DioException catch (e) {
      return GenericResponse(
        codigo: e.response?.statusCode ?? 500,
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "procesar tu depósito",
        ),
        esErrorDeRed: ApiClient.esFalloDeRedOTimeout(e),
      );
    }
  }
}
