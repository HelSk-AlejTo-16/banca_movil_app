import 'package:flutter/material.dart';
import '../models/generic_response.dart';
import '../models/payment_models.dart';
import '../services/payment_service.dart';

class PaymentProvider extends ChangeNotifier {
  final PaymentService _paymentService = PaymentService();

  bool _isProcessing = false;
  String? _errorMessage;
  PagoResponse? _ultimoComprobante;
  List<PagoResponse> _historialExitoso = [];
  List<PagoResponse> _historialPendiente = [];
  List<PagoResponse> _historialFallido = [];
  bool _isLoadingHistorial = false;
  bool _isLoadingPendientes = false;
  bool _isLoadingFallidos = false;
  bool _ultimoFalloFueRed = false;
  DateTime? _inicioUltimaOperacion;

  bool get isProcessing => _isProcessing;
  String? get errorMessage => _errorMessage;
  PagoResponse? get ultimoComprobante => _ultimoComprobante;
  List<PagoResponse> get historialExitoso => _historialExitoso;
  List<PagoResponse> get historialPendiente => _historialPendiente;
  List<PagoResponse> get historialFallido => _historialFallido;
  bool get isLoadingHistorial => _isLoadingHistorial;
  bool get isLoadingPendientes => _isLoadingPendientes;
  bool get isLoadingFallidos => _isLoadingFallidos;
  bool get ultimoFalloFueRed => _ultimoFalloFueRed;

  Future<bool> pagarServicio({
    required String numCuenta,
    required String pinAutorizacion,
    required String idServicio,
    required String idProducto,
    required String referencia,
    required double monto,
  }) async {
    _isProcessing = true;
    _errorMessage = null;
    _ultimoComprobante = null;
    _ultimoFalloFueRed = false;
    _inicioUltimaOperacion = DateTime.now().toUtc().subtract(const Duration(minutes: 2));
    notifyListeners();

    final request = PagoServicioRequest(
      numCuenta: numCuenta,
      pinAutorizacion: pinAutorizacion,
      idServicio: idServicio,
      idProducto: idProducto,
      referencia: referencia.trim(),
      monto: monto,
    );

    final GenericResponse<PagoResponse> response = await _paymentService.pagarServicio(request);
    _isProcessing = false;

    if (response.isSuccess && response.datos != null) {
      _ultimoComprobante = response.datos!;
      notifyListeners();
      return true;
    } else {
      _errorMessage = response.mensaje.isNotEmpty
          ? response.mensaje
          : "La transacción no pudo ser completada.";
      _ultimoFalloFueRed = response.esErrorDeRed && response.datos == null;
      // Si el backend devolvió el objeto PagoResponse con estado PENDIENTE_CONCILIACION
      if (response.datos != null) {
        _ultimoComprobante = response.datos!;
      }
      notifyListeners();
      return false;
    }
  }

  Future<bool> recargarTiempoAire({
    required String numCuenta,
    required String pinAutorizacion,
    required String idServicio,
    required String idProducto,
    required String telefono,
    required double monto,
  }) async {
    _isProcessing = true;
    _errorMessage = null;
    _ultimoComprobante = null;
    _ultimoFalloFueRed = false;
    _inicioUltimaOperacion = DateTime.now().toUtc().subtract(const Duration(minutes: 2));
    notifyListeners();

    final request = RecargaRequest(
      numCuenta: numCuenta,
      pinAutorizacion: pinAutorizacion,
      idServicio: idServicio,
      idProducto: idProducto,
      telefono: telefono.trim(),
      monto: monto,
    );

    final GenericResponse<PagoResponse> response = await _paymentService.recargarTiempoAire(request);
    _isProcessing = false;

    if (response.isSuccess && response.datos != null) {
      _ultimoComprobante = response.datos!;
      notifyListeners();
      return true;
    } else {
      _errorMessage = response.mensaje.isNotEmpty
          ? response.mensaje
          : "La recarga no pudo ser completada.";
      _ultimoFalloFueRed = response.esErrorDeRed && response.datos == null;
      if (response.datos != null) {
        _ultimoComprobante = response.datos!;
      }
      notifyListeners();
      return false;
    }
  }

  /// Consulta el historial reciente cuando se perdió internet a mitad de un pago o recarga.
  Future<({bool consultaExitosa, PagoResponse? comprobanteRecuperado})> verificarOperacionTrasCorteRed({
    required String numCuenta,
    required String idProducto,
    required String referencia,
    required double monto,
  }) async {
    _isProcessing = true;
    notifyListeners();

    final response = await _paymentService.consultarHistorial(estado: null, pagina: 0, tamano: 15);
    _isProcessing = false;

    if (!response.isSuccess || response.datos == null) {
      notifyListeners();
      return (consultaExitosa: false, comprobanteRecuperado: null);
    }

    final umbral = _inicioUltimaOperacion ?? DateTime.now().toUtc().subtract(const Duration(minutes: 10));
    final refBuscada = referencia.trim().toLowerCase();
    final prodBuscado = idProducto.trim();

    PagoResponse? coincidencia;
    for (final item in response.datos!) {
      final mismaCuenta = item.numCuenta.isEmpty || item.numCuenta == numCuenta;
      final mismoProducto = item.idProducto.trim() == prodBuscado;
      final mismaRef = item.referencia.trim().toLowerCase() == refBuscada;
      final mismoMonto = (item.monto - monto).abs() < 0.01;
      final estadoRecuperable = item.esExitoso || item.esPendienteConciliacion;

      if (mismaCuenta && mismoProducto && mismaRef && mismoMonto && estadoRecuperable) {
        final fechaItem = item.creadoEn != null ? DateTime.tryParse(item.creadoEn!)?.toUtc() : null;
        if (fechaItem == null || !fechaItem.isBefore(umbral)) {
          coincidencia = item;
          break;
        }
      }
    }

    _ultimoFalloFueRed = false;
    if (coincidencia != null) {
      _ultimoComprobante = coincidencia;
      await cargarHistorialExitoso();
      await cargarHistorialPendiente();
    }
    notifyListeners();
    return (consultaExitosa: true, comprobanteRecuperado: coincidencia);
  }

  Future<void> cargarHistorialExitoso() async {
    _isLoadingHistorial = true;
    notifyListeners();

    // Rúbrica: Consultar únicamente operaciones exitosas
    final response = await _paymentService.consultarHistorial(estado: "EXITOSO");
    _isLoadingHistorial = false;

    if (response.isSuccess && response.datos != null) {
      _historialExitoso = response.datos!;
    }
    notifyListeners();
  }

  Future<void> cargarHistorialPendiente() async {
    _isLoadingPendientes = true;
    notifyListeners();

    final response = await _paymentService.consultarHistorial(estado: "PENDIENTE_CONCILIACION");
    _isLoadingPendientes = false;

    if (response.isSuccess && response.datos != null) {
      _historialPendiente = response.datos!;
    }
    notifyListeners();
  }

  Future<void> cargarHistorialFallido() async {
    _isLoadingFallidos = true;
    notifyListeners();

    final resultados = await Future.wait([
      _paymentService.consultarHistorial(estado: "RECHAZADO"),
      _paymentService.consultarHistorial(estado: "REVERTIDO"),
    ]);
    _isLoadingFallidos = false;

    final combinados = <PagoResponse>[];
    for (final resp in resultados) {
      if (resp.isSuccess && resp.datos != null) {
        combinados.addAll(resp.datos!);
      }
    }
    combinados.sort((a, b) => (b.creadoEn ?? '').compareTo(a.creadoEn ?? ''));
    _historialFallido = combinados;
    notifyListeners();
  }

  Future<bool> conciliarOperacion(String upc) async {
    _isProcessing = true;
    _errorMessage = null;
    notifyListeners();

    final response = await _paymentService.conciliarPago(upc);
    _isProcessing = false;

    if (response.isSuccess && response.datos != null) {
      _ultimoComprobante = response.datos!;
      await cargarHistorialExitoso();
      await cargarHistorialPendiente();
      notifyListeners();
      return true;
    } else {
      _errorMessage = response.mensaje;
      notifyListeners();
      return false;
    }
  }

  void limpiar() {
    _isProcessing = false;
    _errorMessage = null;
    _ultimoComprobante = null;
    _ultimoFalloFueRed = false;
    _inicioUltimaOperacion = null;
    _historialExitoso = [];
    _historialPendiente = [];
    _historialFallido = [];
    _isLoadingHistorial = false;
    _isLoadingPendientes = false;
    _isLoadingFallidos = false;
    notifyListeners();
  }
}
