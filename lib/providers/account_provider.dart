import 'package:flutter/material.dart';
import '../models/account_models.dart';
import '../services/account_service.dart';
import '../services/storage_service.dart';

class AccountProvider extends ChangeNotifier {
  final AccountService _accountService = AccountService();

  bool _isLoading = false;
  String? _errorMessage;
  List<CuentaBancaria> _cuentas = [];
  CuentaBancaria? _cuentaSeleccionada;
  double _saldoActual = 0.0;
  bool _ocultarSaldo = false;
  bool _ultimoFalloFueRed = false;
  String? _claveDepositoEnDuda;
  double? _saldoAntesDepositoEnDuda;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<CuentaBancaria> get cuentas => _cuentas;
  CuentaBancaria? get cuentaSeleccionada => _cuentaSeleccionada;
  double get saldoActual => _saldoActual;
  bool get ocultarSaldo => _ocultarSaldo;
  bool get ultimoFalloFueRed => _ultimoFalloFueRed;

  Future<void> cargarPreferenciaPrivacidad() async {
    _ocultarSaldo = await StorageService.obtenerOcultarSaldo();
    notifyListeners();
  }

  Future<void> toggleOcultarSaldo() async {
    _ocultarSaldo = !_ocultarSaldo;
    await StorageService.guardarOcultarSaldo(_ocultarSaldo);
    notifyListeners();
  }

  void seleccionarCuenta(CuentaBancaria cuenta) {
    _cuentaSeleccionada = cuenta;
    _saldoActual = cuenta.saldo;
    notifyListeners();
  }

  Future<void> cargarCuentas() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _ocultarSaldo = await StorageService.obtenerOcultarSaldo();
    final response = await _accountService.obtenerCuentas();
    _isLoading = false;

    if (response.isSuccess && response.datos != null && response.datos!.isNotEmpty) {
      _cuentas = response.datos!;
      _cuentaSeleccionada = _cuentas.first;
      _saldoActual = _cuentaSeleccionada!.saldo;
    } else {
      _errorMessage = response.mensaje.isNotEmpty
          ? response.mensaje
          : "No se encontraron cuentas activas.";
    }
    notifyListeners();
  }

  Future<({bool ok, double? saldoAnterior, double? saldoNuevo})> actualizarSaldo() async {
    if (_cuentaSeleccionada == null) {
      return (ok: false, saldoAnterior: null, saldoNuevo: null);
    }

    final anterior = _saldoActual;
    final response = await _accountService.obtenerSaldo(_cuentaSeleccionada!.numeroCuenta);
    if (response.isSuccess && response.datos != null) {
      _saldoActual = response.datos!;
      notifyListeners();
      return (ok: true, saldoAnterior: anterior, saldoNuevo: _saldoActual);
    }
    return (ok: false, saldoAnterior: anterior, saldoNuevo: null);
  }

  void actualizarSaldoManual(double nuevoSaldo) {
    _saldoActual = nuevoSaldo;
    notifyListeners();
  }

  Future<bool> depositar({
    required double monto,
    String? concepto,
    String? claveIdempotencia,
  }) async {
    if (_cuentaSeleccionada == null) {
      _errorMessage = "No hay una cuenta seleccionada para depositar.";
      _ultimoFalloFueRed = false;
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    _ultimoFalloFueRed = false;
    notifyListeners();

    final numeroCuenta = _cuentaSeleccionada!.numeroCuenta;
    final claveFinal = (claveIdempotencia != null && claveIdempotencia.trim().isNotEmpty)
        ? claveIdempotencia.trim()
        : "dep-${DateTime.now().microsecondsSinceEpoch}";

    // Si reintentamos la misma operación tras una caída de internet, verificar primero si ya se abonó
    if (_claveDepositoEnDuda == claveFinal && _saldoAntesDepositoEnDuda != null) {
      final consultaSaldo = await _accountService.obtenerSaldo(numeroCuenta);
      if (consultaSaldo.isSuccess && consultaSaldo.datos != null) {
        final diferencia = consultaSaldo.datos! - _saldoAntesDepositoEnDuda!;
        if (diferencia >= (monto - 0.01)) {
          _saldoActual = consultaSaldo.datos!;
          _claveDepositoEnDuda = null;
          _saldoAntesDepositoEnDuda = null;
          await cargarCuentas();
          return true;
        }
      }
    }

    final saldoPrevio = _saldoActual;
    final response = await _accountService.depositar(
      numeroCuenta: numeroCuenta,
      monto: monto,
      concepto: concepto,
      claveIdempotencia: claveFinal,
    );

    if (response.isSuccess && response.datos != null) {
      _saldoActual = response.datos!;
      _claveDepositoEnDuda = null;
      _saldoAntesDepositoEnDuda = null;
      await cargarCuentas();
      return true;
    } else {
      _isLoading = false;
      _ultimoFalloFueRed = response.esErrorDeRed;
      if (response.esErrorDeRed) {
        _claveDepositoEnDuda = claveFinal;
        _saldoAntesDepositoEnDuda ??= saldoPrevio;
      }
      _errorMessage = response.mensaje.isNotEmpty
          ? response.mensaje
          : "No fue posible realizar el depósito.";
      notifyListeners();
      return false;
    }
  }

  void limpiar() {
    _isLoading = false;
    _errorMessage = null;
    _ultimoFalloFueRed = false;
    _claveDepositoEnDuda = null;
    _saldoAntesDepositoEnDuda = null;
    _cuentas = [];
    _cuentaSeleccionada = null;
    _saldoActual = 0.0;
    notifyListeners();
  }
}
