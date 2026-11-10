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
  bool _isLoadingHistorial = false;

  bool get isProcessing => _isProcessing;
  String? get errorMessage => _errorMessage;
  PagoResponse? get ultimoComprobante => _ultimoComprobante;
  List<PagoResponse> get historialExitoso => _historialExitoso;
  bool get isLoadingHistorial => _isLoadingHistorial;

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
      if (response.datos != null) {
        _ultimoComprobante = response.datos!;
      }
      notifyListeners();
      return false;
    }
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

  Future<bool> conciliarOperacion(String upc) async {
    _isProcessing = true;
    _errorMessage = null;
    notifyListeners();

    final response = await _paymentService.conciliarPago(upc);
    _isProcessing = false;

    if (response.isSuccess && response.datos != null) {
      _ultimoComprobante = response.datos!;
      await cargarHistorialExitoso();
      notifyListeners();
      return true;
    } else {
      _errorMessage = response.mensaje;
      notifyListeners();
      return false;
    }
  }
}
