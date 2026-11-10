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
      if (e.response?.data != null) {
        final data = e.response!.data;
        PagoResponse? pago;
        if (data is Map && data['datos'] != null) {
          pago = PagoResponse.fromJson(data['datos']);
        }
        return GenericResponse<PagoResponse>(
          codigo: data is Map && data['codigo'] is int ? data['codigo'] : (e.response?.statusCode ?? 500),
          mensaje: data is Map && data['mensaje'] != null ? data['mensaje'].toString() : "Error al procesar pago",
          datos: pago,
        );
      }
      return GenericResponse(
        codigo: e.response?.statusCode ?? 500,
        mensaje: "Error de comunicación al procesar el pago: ${e.message}",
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
      if (e.response?.data != null) {
        final data = e.response!.data;
        PagoResponse? pago;
        if (data is Map && data['datos'] != null) {
          pago = PagoResponse.fromJson(data['datos']);
        }
        return GenericResponse<PagoResponse>(
          codigo: data is Map && data['codigo'] is int ? data['codigo'] : (e.response?.statusCode ?? 500),
          mensaje: data is Map && data['mensaje'] != null ? data['mensaje'].toString() : "Error al procesar recarga",
          datos: pago,
        );
      }
      return GenericResponse(
        codigo: e.response?.statusCode ?? 500,
        mensaje: "Error de comunicación al procesar la recarga: ${e.message}",
      );
    }
  }

  Future<GenericResponse<List<PagoResponse>>> consultarHistorial({
    String estado = "EXITOSO",
    int pagina = 0,
    int tamano = 50,
  }) async {
    try {
      final response = await _dio.post(
        ApiConstants.pagoHistorial,
        data: {
          'estado': estado,
          'pagina': pagina,
          'tamano': tamano,
        },
      );

      return GenericResponse.fromJson(response.data, (datos) {
        List<dynamic> elementos = [];
        if (datos is Map && datos['elementos'] != null) {
          elementos = datos['elementos'];
        } else if (datos is List) {
          elementos = datos;
        }
        return elementos.map((item) => PagoResponse.fromJson(item)).toList();
      });
    } on DioException catch (e) {
      return GenericResponse(
        codigo: e.response?.statusCode ?? 500,
        mensaje: e.response?.data?['mensaje']?.toString() ?? "Error al obtener historial: ${e.message}",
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
      if (e.response?.data != null) {
        final data = e.response!.data;
        PagoResponse? pago;
        if (data is Map && data['datos'] != null) {
          pago = PagoResponse.fromJson(data['datos']);
        }
        return GenericResponse<PagoResponse>(
          codigo: data is Map && data['codigo'] is int ? data['codigo'] : (e.response?.statusCode ?? 500),
          mensaje: data is Map && data['mensaje'] != null ? data['mensaje'].toString() : "Error al conciliar transacción",
          datos: pago,
        );
      }
      return GenericResponse(
        codigo: e.response?.statusCode ?? 500,
        mensaje: "Error al conciliar transacción: ${e.message}",
      );
    }
  }
}
