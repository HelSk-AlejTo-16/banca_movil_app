import 'package:flutter/material.dart';
import '../models/product_model.dart';
import '../services/product_service.dart';

class CatalogProvider extends ChangeNotifier {
  final ProductService _productService = ProductService();

  bool _isLoading = false;
  String? _errorMessage;
  List<Producto> _todosLosProductos = [];
  List<Producto> _productosFiltrados = [];

  String _categoriaSeleccionada = "Todos";
  String _filtroTexto = "";

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<Producto> get productos => _productosFiltrados;
  String get categoriaSeleccionada => _categoriaSeleccionada;
  String get filtroTexto => _filtroTexto;

  List<String> get categoriasDisponibles {
    Set<String> categorias = {"Todos", "Telefonía", "Electricidad", "Agua", "Internet y TV", "Servicios Públicos"};
    for (var p in _todosLosProductos) {
      categorias.add(p.categoria);
    }
    return categorias.toList();
  }

  Future<void> cargarCatalogo() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final response = await _productService.obtenerProductos();
    _isLoading = false;

    if (response.isSuccess && response.datos != null) {
      _todosLosProductos = response.datos!.where((p) => p.activo).toList();
      _aplicarFiltros();
    } else {
      _errorMessage = response.mensaje.isNotEmpty
          ? response.mensaje
          : "No fue posible cargar el catálogo de productos.";
    }
    notifyListeners();
  }

  void seleccionarCategoria(String categoria) {
    _categoriaSeleccionada = categoria;
    _aplicarFiltros();
  }

  void buscar(String query) {
    _filtroTexto = query.trim().toLowerCase();
    _aplicarFiltros();
  }

  void _aplicarFiltros() {
    _productosFiltrados = _todosLosProductos.where((p) {
      // Filtro por categoría
      bool coincideCategoria = _categoriaSeleccionada == "Todos" ||
          p.categoria.toLowerCase() == _categoriaSeleccionada.toLowerCase();

      // Filtro por texto (servicio o producto)
      bool coincideTexto = _filtroTexto.isEmpty ||
          p.servicio.toLowerCase().contains(_filtroTexto) ||
          p.producto.toLowerCase().contains(_filtroTexto);

      return coincideCategoria && coincideTexto;
    }).toList();
    notifyListeners();
  }
}
