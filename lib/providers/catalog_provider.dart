import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/product_model.dart';
import '../services/product_service.dart';

class CatalogProvider extends ChangeNotifier {
  final ProductService _productService = ProductService();

  bool _isLoading = false;
  String? _errorMessage;

  // Respaldo en memoria cuando el servidor remoto aún no expone endpoints POST paginados
  List<Producto> _respaldoProductos = [];
  bool? _servidorSoportaPaginacionRemota;

  // Estado actual de vista y filtros
  bool _vistaPorServicios = true;
  String _categoriaSeleccionada = "Todos";
  String? _servicioSeleccionado;
  String _filtroTexto = "";

  // Estado de paginación
  int _paginaActual = 0;
  int _tamanoPagina = 8;
  int _totalElementos = 0;
  int _totalPaginas = 1;
  List<ServicioResumen> _serviciosPagina = [];
  List<Producto> _productosPagina = [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get vistaPorServicios => _vistaPorServicios;
  String get categoriaSeleccionada => _categoriaSeleccionada;
  String? get servicioSeleccionado => _servicioSeleccionado;
  String get filtroTexto => _filtroTexto;

  int get paginaActual => _paginaActual;
  int get tamanoPagina => _tamanoPagina;
  int get totalElementos => _totalElementos;
  int get totalPaginas => _totalPaginas;
  bool get esPrimeraPagina => _paginaActual <= 0;
  bool get esUltimaPagina => _paginaActual >= (_totalPaginas - 1);

  List<ServicioResumen> get serviciosPagina => _serviciosPagina;
  List<Producto> get productos => _productosPagina;

  String? buscarLegendPorIdProducto(String idProducto) {
    final id = int.tryParse(idProducto.trim());
    if (id == null) return null;
    for (final lista in [_productosPagina, _respaldoProductos]) {
      for (final item in lista) {
        if (item.idProducto == id &&
            item.legend != null &&
            item.legend!.trim().isNotEmpty) {
          return item.legend!.replaceAll(RegExp(r'\s+'), ' ').trim();
        }
      }
    }
    return null;
  }

  int get rangoInicio => _totalElementos == 0 ? 0 : (_paginaActual * _tamanoPagina) + 1;
  int get rangoFin => math.min((_paginaActual + 1) * _tamanoPagina, _totalElementos);

  List<String> get categoriasDisponibles {
    final categorias = <String>{
      "Todos",
      "Telefonía",
      "Electricidad",
      "Agua",
      "Internet y TV",
      "Gas",
      "Entretenimiento",
      "Servicios Públicos",
    };
    for (final p in _respaldoProductos) {
      categorias.add(p.categoria);
    }
    return categorias.toList();
  }

  Future<void> cargarCatalogo() async {
    _paginaActual = 0;
    await _cargarPaginaActual();
  }

  Future<void> seleccionarCategoria(String categoria) async {
    _categoriaSeleccionada = categoria;
    _servicioSeleccionado = null;
    _paginaActual = 0;
    await _cargarPaginaActual();
  }

  Future<void> cambiarModoVista(bool porServicios) async {
    if (_vistaPorServicios == porServicios && _servicioSeleccionado == null) return;
    _vistaPorServicios = porServicios;
    if (porServicios) {
      _servicioSeleccionado = null;
    }
    _paginaActual = 0;
    await _cargarPaginaActual();
  }

  Future<void> seleccionarServicio(String servicio) async {
    _servicioSeleccionado = servicio;
    _vistaPorServicios = false;
    _paginaActual = 0;
    await _cargarPaginaActual();
  }

  Future<void> limpiarServicioSeleccionado() async {
    _servicioSeleccionado = null;
    _vistaPorServicios = true;
    _paginaActual = 0;
    await _cargarPaginaActual();
  }

  Future<void> buscar(String query) async {
    _filtroTexto = query.trim();
    _paginaActual = 0;
    await _cargarPaginaActual();
  }

  Future<void> cambiarTamanoPagina(int nuevoTamano) async {
    if (_tamanoPagina == nuevoTamano) return;
    _tamanoPagina = nuevoTamano;
    _paginaActual = 0;
    await _cargarPaginaActual();
  }

  Future<void> irAPagina(int pagina) async {
    if (pagina < 0 || pagina >= _totalPaginas || pagina == _paginaActual) return;
    _paginaActual = pagina;
    await _cargarPaginaActual();
  }

  Future<void> paginaSiguiente() => irAPagina(_paginaActual + 1);
  Future<void> paginaAnterior() => irAPagina(_paginaActual - 1);

  Future<void> _cargarPaginaActual() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    // Intentar paginación nativa en servidor si no sabemos o sí está soportada
    if (_servidorSoportaPaginacionRemota != false) {
      final exitoRemoto = await _intentarCargaPaginadaRemota();
      if (exitoRemoto) {
        _isLoading = false;
        notifyListeners();
        return;
      }
    }

    // Respaldo compatible con servidores que solo exponen GET /productos: carga una vez y pagina localmente
    if (_respaldoProductos.isEmpty) {
      final response = await _productService.obtenerProductos();
      if (!response.isSuccess || response.datos == null) {
        _isLoading = false;
        _errorMessage = response.mensaje.isNotEmpty
            ? response.mensaje
            : "No fue posible cargar el catálogo de productos.";
        notifyListeners();
        return;
      }
      _respaldoProductos = response.datos!.where((p) => p.activo).toList();
    }

    _aplicarPaginacionLocal();
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> _intentarCargaPaginadaRemota() async {
    if (_vistaPorServicios && _servicioSeleccionado == null) {
      final resp = await _productService.buscarServiciosPaginados(
        pagina: _paginaActual,
        tamano: _tamanoPagina,
        busqueda: _filtroTexto,
        categoria: _categoriaSeleccionada,
      );
      if (resp.isSuccess && resp.datos != null) {
        _servidorSoportaPaginacionRemota = true;
        final pag = resp.datos!;
        _serviciosPagina = pag.contenido;
        _paginaActual = pag.pagina;
        _totalElementos = pag.totalElementos;
        _totalPaginas = pag.totalPaginas;
        return true;
      }
      if (resp.codigo == 404 || resp.codigo == 405) {
        _servidorSoportaPaginacionRemota = false;
      }
      return false;
    } else {
      final resp = await _productService.buscarProductosPaginados(
        pagina: _paginaActual,
        tamano: _tamanoPagina,
        busqueda: _filtroTexto,
        categoria: _categoriaSeleccionada,
        servicio: _servicioSeleccionado,
      );
      if (resp.isSuccess && resp.datos != null) {
        _servidorSoportaPaginacionRemota = true;
        final pag = resp.datos!;
        _productosPagina = pag.contenido;
        _paginaActual = pag.pagina;
        _totalElementos = pag.totalElementos;
        _totalPaginas = pag.totalPaginas;
        return true;
      }
      if (resp.codigo == 404 || resp.codigo == 405) {
        _servidorSoportaPaginacionRemota = false;
      }
      return false;
    }
  }

  void _aplicarPaginacionLocal() {
    final textoLower = _filtroTexto.toLowerCase();
    final servicioLower = _servicioSeleccionado?.toLowerCase();

    final filtrados = _respaldoProductos.where((p) {
      final coincideCat = _categoriaSeleccionada == "Todos" ||
          p.categoria.toLowerCase() == _categoriaSeleccionada.toLowerCase();
      final coincideServ =
          servicioLower == null || p.servicio.trim().toLowerCase() == servicioLower;
      final coincideTxt = textoLower.isEmpty ||
          p.servicio.toLowerCase().contains(textoLower) ||
          p.producto.toLowerCase().contains(textoLower);
      return coincideCat && coincideServ && coincideTxt;
    }).toList();

    if (_vistaPorServicios && _servicioSeleccionado == null) {
      final agrupados = <String, List<Producto>>{};
      for (final p in filtrados) {
        final key = p.servicio.trim().toLowerCase();
        agrupados.putIfAbsent(key, () => []).add(p);
      }

      final servicios = agrupados.values.map((lista) {
        final base = lista.first;
        double minP = lista.first.precio;
        double maxP = lista.first.precio;
        for (final item in lista) {
          if (item.precio < minP) minP = item.precio;
          if (item.precio > maxP) maxP = item.precio;
        }
        return ServicioResumen(
          idServicio: base.idServicio,
          servicio: base.servicio,
          tipoFront: base.tipoFront,
          categoria: base.categoria,
          totalProductos: lista.length,
          precioMinimo: minP,
          precioMaximo: maxP,
        );
      }).toList()
        ..sort((a, b) => a.servicio.toLowerCase().compareTo(b.servicio.toLowerCase()));

      _totalElementos = servicios.length;
      _totalPaginas = _totalElementos == 0 ? 1 : (_totalElementos / _tamanoPagina).ceil();
      if (_paginaActual >= _totalPaginas) _paginaActual = _totalPaginas - 1;
      final desde = _paginaActual * _tamanoPagina;
      final hasta = math.min(desde + _tamanoPagina, _totalElementos);
      _serviciosPagina = desde >= _totalElementos ? [] : servicios.sublist(desde, hasta);
    } else {
      filtrados.sort((a, b) {
        final cmpServ = a.servicio.toLowerCase().compareTo(b.servicio.toLowerCase());
        if (cmpServ != 0) return cmpServ;
        final cmpPrecio = a.precio.compareTo(b.precio);
        if (cmpPrecio != 0) return cmpPrecio;
        return a.producto.toLowerCase().compareTo(b.producto.toLowerCase());
      });

      _totalElementos = filtrados.length;
      _totalPaginas = _totalElementos == 0 ? 1 : (_totalElementos / _tamanoPagina).ceil();
      if (_paginaActual >= _totalPaginas) _paginaActual = _totalPaginas - 1;
      final desde = _paginaActual * _tamanoPagina;
      final hasta = math.min(desde + _tamanoPagina, _totalElementos);
      _productosPagina = desde >= _totalElementos ? [] : filtrados.sublist(desde, hasta);
    }
  }
}
