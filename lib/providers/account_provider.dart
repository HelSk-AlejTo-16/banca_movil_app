import 'package:flutter/material.dart';
import '../models/account_models.dart';
import '../services/account_service.dart';

class AccountProvider extends ChangeNotifier {
  final AccountService _accountService = AccountService();

  bool _isLoading = false;
  String? _errorMessage;
  List<CuentaBancaria> _cuentas = [];
  CuentaBancaria? _cuentaSeleccionada;
  double _saldoActual = 0.0;
  bool _ocultarSaldo = false;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<CuentaBancaria> get cuentas => _cuentas;
  CuentaBancaria? get cuentaSeleccionada => _cuentaSeleccionada;
  double get saldoActual => _saldoActual;
  bool get ocultarSaldo => _ocultarSaldo;

  void toggleOcultarSaldo() {
    _ocultarSaldo = !_ocultarSaldo;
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

  Future<void> actualizarSaldo() async {
    if (_cuentaSeleccionada == null) return;

    final response = await _accountService.obtenerSaldo(_cuentaSeleccionada!.numeroCuenta);
    if (response.isSuccess && response.datos != null) {
      _saldoActual = response.datos!;
      notifyListeners();
    }
  }

  void actualizarSaldoManual(double nuevoSaldo) {
    _saldoActual = nuevoSaldo;
    notifyListeners();
  }
}
