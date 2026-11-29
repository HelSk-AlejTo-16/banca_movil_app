import 'package:flutter/material.dart';
import '../models/admin_models.dart';
import '../services/admin_service.dart';

class AdminProvider extends ChangeNotifier {
  final AdminService _adminService = AdminService();

  bool _isLoading = false;
  bool _isActionLoading = false;
  String? _errorMessage;

  AdminResumen? _resumen;
  AdminPaginaUsuarios? _paginaUsuarios;

  String _busqueda = '';
  bool? _filtroActivo;
  String? _filtroRol;
  bool _soloBloqueados = false;
  int _paginaActual = 0;

  bool get isLoading => _isLoading;
  bool get isActionLoading => _isActionLoading;
  String? get errorMessage => _errorMessage;
  AdminResumen? get resumen => _resumen;
  AdminPaginaUsuarios? get paginaUsuarios => _paginaUsuarios;
  List<AdminUsuarioItem> get usuarios => _paginaUsuarios?.contenido ?? const [];

  String get busqueda => _busqueda;
  bool? get filtroActivo => _filtroActivo;
  String? get filtroRol => _filtroRol;
  bool get soloBloqueados => _soloBloqueados;
  int get paginaActual => _paginaActual;

  Future<void> cargarDashboard({bool resetPagina = false}) async {
    if (resetPagina) {
      _paginaActual = 0;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final results = await Future.wait([
      _adminService.obtenerResumen(),
      _adminService.buscarUsuarios(
        busqueda: _busqueda,
        activo: _filtroActivo,
        rol: _filtroRol,
        soloBloqueados: _soloBloqueados,
        pagina: _paginaActual,
        tamano: 15,
      ),
    ]);

    final resumenResp = results[0] as dynamic;
    final usuariosResp = results[1] as dynamic;

    if (resumenResp.isSuccess && resumenResp.datos != null) {
      _resumen = resumenResp.datos as AdminResumen;
    } else {
      _errorMessage = resumenResp.mensaje as String;
    }

    if (usuariosResp.isSuccess && usuariosResp.datos != null) {
      _paginaUsuarios = usuariosResp.datos as AdminPaginaUsuarios;
    } else {
      _errorMessage ??= usuariosResp.mensaje as String;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> actualizarFiltros({
    String? busqueda,
    bool? activo,
    bool limpiarActivo = false,
    String? rol,
    bool limpiarRol = false,
    bool? soloBloqueados,
  }) async {
    if (busqueda != null) _busqueda = busqueda;
    if (limpiarActivo) {
      _filtroActivo = null;
    } else if (activo != null) {
      _filtroActivo = activo;
    }
    if (limpiarRol) {
      _filtroRol = null;
    } else if (rol != null) {
      _filtroRol = rol;
    }
    if (soloBloqueados != null) _soloBloqueados = soloBloqueados;
    await cargarDashboard(resetPagina: true);
  }

  Future<void> cambiarPagina(int nuevaPagina) async {
    if (nuevaPagina < 0) return;
    _paginaActual = nuevaPagina;
    await cargarDashboard();
  }

  Future<AdminUsuarioItem?> cambiarEstado(String idCliente, bool activo) async {
    _isActionLoading = true;
    _errorMessage = null;
    notifyListeners();

    final resp = await _adminService.cambiarEstadoUsuario(
      idCliente: idCliente,
      activo: activo,
    );
    _isActionLoading = false;

    if (resp.isSuccess && resp.datos != null) {
      _reemplazarUsuarioEnLista(resp.datos!);
      await _refrescarResumenSilencioso();
      notifyListeners();
      return resp.datos;
    }

    _errorMessage = resp.mensaje;
    notifyListeners();
    return null;
  }

  Future<AdminUsuarioItem?> cambiarRol(String idCliente, String rol) async {
    _isActionLoading = true;
    _errorMessage = null;
    notifyListeners();

    final resp = await _adminService.cambiarRolUsuario(
      idCliente: idCliente,
      rol: rol,
    );
    _isActionLoading = false;

    if (resp.isSuccess && resp.datos != null) {
      _reemplazarUsuarioEnLista(resp.datos!);
      notifyListeners();
      return resp.datos;
    }

    _errorMessage = resp.mensaje;
    notifyListeners();
    return null;
  }

  Future<AdminUsuarioItem?> desbloquearUsuario(String idCliente) async {
    _isActionLoading = true;
    _errorMessage = null;
    notifyListeners();

    final resp = await _adminService.desbloquearUsuario(idCliente);
    _isActionLoading = false;

    if (resp.isSuccess && resp.datos != null) {
      _reemplazarUsuarioEnLista(resp.datos!);
      await _refrescarResumenSilencioso();
      notifyListeners();
      return resp.datos;
    }

    _errorMessage = resp.mensaje;
    notifyListeners();
    return null;
  }

  Future<AdminUsuarioItem?> forzarCierreSesion(String idCliente) async {
    _isActionLoading = true;
    _errorMessage = null;
    notifyListeners();

    final resp = await _adminService.forzarCierreSesion(idCliente);
    _isActionLoading = false;

    if (resp.isSuccess && resp.datos != null) {
      _reemplazarUsuarioEnLista(resp.datos!);
      notifyListeners();
      return resp.datos;
    }

    _errorMessage = resp.mensaje;
    notifyListeners();
    return null;
  }

  Future<AdminUsuarioItem?> reiniciarTotp(String idCliente) async {
    _isActionLoading = true;
    _errorMessage = null;
    notifyListeners();

    final resp = await _adminService.reiniciarTotp(idCliente);
    _isActionLoading = false;

    if (resp.isSuccess && resp.datos != null) {
      _reemplazarUsuarioEnLista(resp.datos!);
      notifyListeners();
      return resp.datos;
    }

    _errorMessage = resp.mensaje;
    notifyListeners();
    return null;
  }

  Future<bool> abonarSaldoACuenta({
    required String idCliente,
    required String numeroCuenta,
    required double monto,
    String? concepto,
  }) async {
    _isActionLoading = true;
    _errorMessage = null;
    notifyListeners();

    final resp = await _adminService.abonarSaldo(
      numeroCuenta: numeroCuenta,
      monto: monto,
      concepto: concepto,
    );

    if (resp.isSuccess) {
      await cargarDashboard();
      _isActionLoading = false;
      notifyListeners();
      return true;
    }

    _isActionLoading = false;
    _errorMessage = resp.mensaje;
    notifyListeners();
    return false;
  }

  Future<void> _refrescarResumenSilencioso() async {
    final resp = await _adminService.obtenerResumen();
    if (resp.isSuccess && resp.datos != null) {
      _resumen = resp.datos;
    }
  }

  void _reemplazarUsuarioEnLista(AdminUsuarioItem actualizado) {
    if (_paginaUsuarios == null) return;
    final actualizados = _paginaUsuarios!.contenido
        .map((u) => u.idCliente == actualizado.idCliente ? actualizado : u)
        .toList();
    _paginaUsuarios = AdminPaginaUsuarios(
      contenido: actualizados,
      pagina: _paginaUsuarios!.pagina,
      tamano: _paginaUsuarios!.tamano,
      totalElementos: _paginaUsuarios!.totalElementos,
      totalPaginas: _paginaUsuarios!.totalPaginas,
      primera: _paginaUsuarios!.primera,
      ultima: _paginaUsuarios!.ultima,
    );
  }

  void limpiar() {
    _resumen = null;
    _paginaUsuarios = null;
    _busqueda = '';
    _filtroActivo = null;
    _filtroRol = null;
    _soloBloqueados = false;
    _paginaActual = 0;
    _errorMessage = null;
    _isLoading = false;
    _isActionLoading = false;
    notifyListeners();
  }
}
