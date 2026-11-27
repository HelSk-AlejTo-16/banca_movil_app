import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../models/generic_response.dart';
import '../models/payment_models.dart';
import 'api_client.dart';

class PaymentService {
  final Dio _dio = ApiClient().dio;

  Future<GenericResponse<PagoResponse>> pagarServicio(PagoServicioRequest request) async {
    try {
      final response = await _dio.post(
        ApiConstants.pagoServicios,
        data: request.toJson(),
      );

      return GenericResponse.fromJson(
        response.data,
        (datos) => PagoResponse.fromJson(datos),
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      PagoResponse? pago;
      if (data is Map && data['datos'] != null) {
        pago = PagoResponse.fromJson(data['datos']);
      }
      return GenericResponse<PagoResponse>(
        codigo: (data is Map && data['codigo'] is int)
            ? data['codigo']
            : (e.response?.statusCode ?? 500),
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "procesar el pago del servicio",
        ),
        datos: pago,
        esErrorDeRed: ApiClient.esFalloDeRedOTimeout(e),
      );
    }
  }

  Future<GenericResponse<PagoResponse>> recargarTiempoAire(RecargaRequest request) async {
    try {
      final response = await _dio.post(
        ApiConstants.pagoRecargas,
        data: request.toJson(),
      );

      return GenericResponse.fromJson(
        response.data,
        (datos) => PagoResponse.fromJson(datos),
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      PagoResponse? pago;
      if (data is Map && data['datos'] != null) {
        pago = PagoResponse.fromJson(data['datos']);
      }
      return GenericResponse<PagoResponse>(
        codigo: (data is Map && data['codigo'] is int)
            ? data['codigo']
            : (e.response?.statusCode ?? 500),
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "procesar tu recarga",
        ),
        datos: pago,
        esErrorDeRed: ApiClient.esFalloDeRedOTimeout(e),
      );
    }
  }

  Future<GenericResponse<List<PagoResponse>>> consultarHistorial({
    String? estado = "EXITOSO",
    int pagina = 0,
    int tamano = 50,
  }) async {
    try {
      final payload = <String, dynamic>{
        'pagina': pagina,
        'tamano': tamano,
      };
      if (estado != null && estado.trim().isNotEmpty) {
        payload['estado'] = estado.trim();
      }

      final response = await _dio.post(
        ApiConstants.pagoHistorial,
        data: payload,
      );

      return GenericResponse.fromJson(response.data, (datos) {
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
            .map((item) => PagoResponse.fromJson(Map<String, dynamic>.from(item)))
            .toList();
      });
    } on DioException catch (e) {
      return GenericResponse(
        codigo: e.response?.statusCode ?? 500,
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "consultar tu historial de operaciones",
        ),
        esErrorDeRed: ApiClient.esFalloDeRedOTimeout(e),
      );
    }
  }

  Future<GenericResponse<PagoResponse>> conciliarPago(String upc, {bool? procesadaPorProveedor}) async {
    try {
      final payload = <String, dynamic>{
        'upc': upc,
      };
      if (procesadaPorProveedor != null) {
        payload['procesadaPorProveedor'] = procesadaPorProveedor;
      }

      final response = await _dio.post(
        ApiConstants.pagoConciliar,
        data: payload,
      );

      return GenericResponse.fromJson(
        response.data,
        (datos) => PagoResponse.fromJson(datos),
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      PagoResponse? pago;
      if (data is Map && data['datos'] != null) {
        pago = PagoResponse.fromJson(data['datos']);
      }
      return GenericResponse<PagoResponse>(
        codigo: (data is Map && data['codigo'] is int)
            ? data['codigo']
            : (e.response?.statusCode ?? 500),
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "verificar el estado de tu operación",
        ),
        datos: pago,
      );
    }
  }
}
