import 'package:flutter/material.dart';
import '../models/auth_models.dart';
import '../models/generic_response.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  bool _isLoading = false;
  bool _isAuthenticated = false;
  String? _errorMessage;

  // Estado del flujo 2FA
  bool _requiere2fa = false;
  String? _ticketTemporal2fa;
  String? _codigoOtpHint; // Para facilitar pruebas y evaluación
  bool _sesionActivaPrevia = false;
  String? _plataformaPrevia;

  String? _correoUsuario;
  String _plataformaActual = "MOVIL";

  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  String? get errorMessage => _errorMessage;

  bool get requiere2fa => _requiere2fa;
  String? get ticketTemporal2fa => _ticketTemporal2fa;
  String? get codigoOtpHint => _codigoOtpHint;
  bool get sesionActivaPrevia => _sesionActivaPrevia;
  String? get plataformaPrevia => _plataformaPrevia;
  String? get correoUsuario => _correoUsuario;
  String get plataformaActual => _plataformaActual;

  void setPlataforma(String plataforma) {
    _plataformaActual = plataforma;
    StorageService.guardarPlataforma(plataforma);
    notifyListeners();
  }

  Future<void> checkSession() async {
    String? token = await StorageService.obtenerToken();
    _correoUsuario = await StorageService.obtenerCorreo();
    _plataformaActual = await StorageService.obtenerPlataforma();
    _isAuthenticated = token != null && token.isNotEmpty;
    notifyListeners();
  }

  Future<bool> iniciarSesion(String correo, String password, {String? plataforma}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    if (plataforma != null) {
      _plataformaActual = plataforma;
      await StorageService.guardarPlataforma(plataforma);
    }

    final request = LoginRequest(
      correo: correo.trim(),
      password: password,
      plataforma: _plataformaActual,
    );

    final GenericResponse<LoginResponse> response = await _authService.login(request);
    _isLoading = false;

    if (response.isSuccess && response.datos != null) {
      final loginData = response.datos!;
      _correoUsuario = correo.trim();
      await StorageService.guardarCorreo(_correoUsuario!);

      if (loginData.requiere2fa) {
        _requiere2fa = true;
        _ticketTemporal2fa = loginData.token;
        _codigoOtpHint = loginData.codigoOtpSimulado;
        _sesionActivaPrevia = loginData.sesionActivaPrevia;
        _plataformaPrevia = loginData.plataformaPrevia;
        notifyListeners();
        return true;
      } else {
        // En caso de sesión directa (si no requiriese 2FA)
        _isAuthenticated = true;
        notifyListeners();
        return true;
      }
    } else {
      _errorMessage = response.mensaje.isNotEmpty
          ? response.mensaje
          : "Error de autenticación. Verifica tus credenciales.";
      notifyListeners();
      return false;
    }
  }

  Future<bool> verificar2fa(String codigoOtp, {bool forzarCierre = false}) async {
    if (_ticketTemporal2fa == null) {
      _errorMessage = "No hay una sesión 2FA en progreso.";
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final request = Verificar2faRequest(
      ticketTemporal: _ticketTemporal2fa!,
      codigoOtp: codigoOtp.trim(),
      forzarCierreSesion: forzarCierre,
    );

    final response = await _authService.verificar2fa(request);
    _isLoading = false;

    if (response.isSuccess) {
      _isAuthenticated = true;
      _requiere2fa = false;
      _ticketTemporal2fa = null;
      _codigoOtpHint = null;
      _sesionActivaPrevia = false;
      _plataformaPrevia = null;
      notifyListeners();
      return true;
    } else {
      _errorMessage = response.mensaje.isNotEmpty
          ? response.mensaje
          : "Código de verificación incorrecto.";
      notifyListeners();
      return false;
    }
  }

  Future<bool> reenviar2fa() async {
    if (_ticketTemporal2fa == null) return false;

    final request = Reenviar2faRequest(ticketTemporal: _ticketTemporal2fa!);
    final response = await _authService.reenviar2fa(request);

    if (response.isSuccess && response.datos != null) {
      _ticketTemporal2fa = response.datos!.token;
      _codigoOtpHint = response.datos!.codigoOtpSimulado;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> cerrarSesion() async {
    _isLoading = true;
    notifyListeners();

    await _authService.logout();

    _isAuthenticated = false;
    _requiere2fa = false;
    _ticketTemporal2fa = null;
    _correoUsuario = null;
    _isLoading = false;
    notifyListeners();
  }

  void forzarExpulsion(String mensaje) {
    _isAuthenticated = false;
    _requiere2fa = false;
    _errorMessage = mensaje;
    notifyListeners();
  }
}
