import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../models/generic_response.dart';
import '../models/product_model.dart';
import 'api_client.dart';

class ProductService {
  final Dio _dio = ApiClient().dio;

  Future<GenericResponse<List<Producto>>> obtenerProductos() async {
    try {
      final response = await _dio.get(ApiConstants.productos);

      // El endpoint de Spring Boot puede devolver { "productos": [...] } o List directamente
      List<dynamic> listaRaw = [];
      if (response.data is Map && response.data['productos'] != null) {
        listaRaw = response.data['productos'];
      } else if (response.data is List) {
        listaRaw = response.data;
      } else if (response.data is Map && response.data['datos'] != null) {
        listaRaw = response.data['datos']['productos'] ?? response.data['datos'];
      }

      List<Producto> productos = listaRaw.map((p) => Producto.fromJson(p)).toList();

      return GenericResponse(
        codigo: 0,
        mensaje: "Catálogo cargado exitosamente.",
        datos: productos,
      );
    } on DioException catch (e) {
      return GenericResponse(
        codigo: e.response?.statusCode ?? 500,
        mensaje: e.response?.data?['mensaje']?.toString() ?? "Error al consultar catálogo: ${e.message}",
      );
    }
  }
}
