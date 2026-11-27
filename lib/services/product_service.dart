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

      List<dynamic> listaRaw = [];
      if (response.data is Map && response.data['productos'] != null) {
        listaRaw = response.data['productos'];
      } else if (response.data is List) {
        listaRaw = response.data;
      } else if (response.data is Map && response.data['datos'] != null) {
        listaRaw = response.data['datos']['productos'] ?? response.data['datos'];
      }

      final productos = listaRaw
          .whereType<Map>()
          .map((p) => Producto.fromJson(Map<String, dynamic>.from(p)))
          .toList();

      return GenericResponse(
        codigo: 0,
        mensaje: "Catálogo cargado exitosamente.",
        datos: productos,
      );
    } on DioException catch (e) {
      return GenericResponse(
        codigo: e.response?.statusCode ?? 500,
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "cargar el catálogo de servicios y productos",
        ),
        esErrorDeRed: ApiClient.esFalloDeRedOTimeout(e),
      );
    }
  }

  Future<GenericResponse<PaginaCatalogo<Producto>>> buscarProductosPaginados({
    required int pagina,
    required int tamano,
    String? busqueda,
    String? categoria,
    String? servicio,
  }) async {
    return _consultarPagina<Producto>(
      endpoint: ApiConstants.productosBuscar,
      pagina: pagina,
      tamano: tamano,
      busqueda: busqueda,
      categoria: categoria,
      servicio: servicio,
      mapper: Producto.fromJson,
    );
  }

  Future<GenericResponse<PaginaCatalogo<ServicioResumen>>> buscarServiciosPaginados({
    required int pagina,
    required int tamano,
    String? busqueda,
    String? categoria,
  }) async {
    return _consultarPagina<ServicioResumen>(
      endpoint: ApiConstants.serviciosBuscar,
      pagina: pagina,
      tamano: tamano,
      busqueda: busqueda,
      categoria: categoria,
      mapper: ServicioResumen.fromJson,
    );
  }

  Future<GenericResponse<PaginaCatalogo<T>>> _consultarPagina<T>({
    required String endpoint,
    required int pagina,
    required int tamano,
    required T Function(Map<String, dynamic>) mapper,
    String? busqueda,
    String? categoria,
    String? servicio,
  }) async {
    try {
      final response = await _dio.post(
        endpoint,
        data: {
          'pagina': pagina,
          'tamano': tamano,
          if (busqueda != null && busqueda.trim().isNotEmpty) 'busqueda': busqueda.trim(),
          if (categoria != null &&
              categoria.trim().isNotEmpty &&
              categoria.trim().toLowerCase() != 'todos')
            'categoria': categoria.trim(),
          if (servicio != null && servicio.trim().isNotEmpty) 'servicio': servicio.trim(),
        },
      );

      return GenericResponse.fromJson(response.data, (datos) {
        final mapa = datos is Map ? Map<String, dynamic>.from(datos) : <String, dynamic>{};
        final rawList = (mapa['contenido'] is List) ? (mapa['contenido'] as List) : <dynamic>[];
        final items = rawList
            .whereType<Map>()
            .map((item) => mapper(Map<String, dynamic>.from(item)))
            .toList();

        final totalElem = mapa['totalElementos'] is int
            ? mapa['totalElementos'] as int
            : int.tryParse(mapa['totalElementos']?.toString() ?? '${items.length}') ?? items.length;
        final totalPag = mapa['totalPaginas'] is int
            ? mapa['totalPaginas'] as int
            : int.tryParse(mapa['totalPaginas']?.toString() ?? '1') ?? 1;
        final pagActual = mapa['pagina'] is int
            ? mapa['pagina'] as int
            : int.tryParse(mapa['pagina']?.toString() ?? '$pagina') ?? pagina;

        return PaginaCatalogo<T>(
          contenido: items,
          pagina: pagActual,
          tamano: tamano,
          totalElementos: totalElem,
          totalPaginas: totalPag < 1 ? 1 : totalPag,
          primera: mapa['primera'] == true || pagActual == 0,
          ultima: mapa['ultima'] == true || pagActual >= (totalPag - 1),
        );
      });
    } on DioException catch (e) {
      return GenericResponse(
        codigo: e.response?.statusCode ?? 500,
        mensaje: ApiClient.mensajeAmigable(
          e,
          accion: "consultar la página del catálogo",
        ),
        esErrorDeRed: ApiClient.esFalloDeRedOTimeout(e),
      );
    }
  }
}
