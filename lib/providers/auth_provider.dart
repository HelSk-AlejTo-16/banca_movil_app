import 'package:flutter/material.dart';
import '../core/constants/api_constants.dart';
import '../models/account_models.dart';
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
  String _metodo2fa = 'TOTP';
  bool _requiereConfigurarTotp = false;
  String? _totpOtpAuthUri;
  String? _totpSecretoManual;

  String? _correoUsuario;
  String _plataformaActual = ApiConstants.plataformaDetectada;
  String _rolUsuario = 'ROLE_USER';
  bool _totpHabilitado = false;
  String _metodo2faPreferido = 'TOTP';
  ClientePerfil? _perfil;

  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  String? get errorMessage => _errorMessage;

  bool get requiere2fa => _requiere2fa;
  String? get ticketTemporal2fa => _ticketTemporal2fa;
  String? get codigoOtpHint => _codigoOtpHint;
  bool get sesionActivaPrevia => _sesionActivaPrevia;
  String? get plataformaPrevia => _plataformaPrevia;
  String get metodo2fa => _metodo2fa;
  bool get requiereConfigurarTotp => _requiereConfigurarTotp;
  String? get totpOtpAuthUri => _totpOtpAuthUri;
  String? get totpSecretoManual => _totpSecretoManual;
  String? get correoUsuario => _correoUsuario;
  String get plataformaActual => _plataformaActual;
  String get rolUsuario => _rolUsuario;
  bool get esAdmin => _rolUsuario == 'ROLE_ADMIN';
  bool get totpHabilitado => _totpHabilitado;
  String get metodo2faPreferido => _metodo2faPreferido;
  ClientePerfil? get perfil => _perfil;

  void setPlataforma(String plataforma) {
    _plataformaActual = plataforma;
    StorageService.guardarPlataforma(plataforma);
    notifyListeners();
  }

  Future<void> checkSession() async {
    String? token = await StorageService.obtenerToken();
    _correoUsuario = await StorageService.obtenerCorreo();
    _rolUsuario = await StorageService.obtenerRol() ?? 'ROLE_USER';
    _plataformaActual = ApiConstants.plataformaDetectada;
    await StorageService.guardarPlataforma(_plataformaActual);
    _isAuthenticated = token != null && token.isNotEmpty;
    notifyListeners();
    if (_isAuthenticated) {
      await cargarRolUsuario();
    }
  }

  Future<bool> iniciarSesion(
    String correo,
    String password, {
    String? plataforma,
    String? metodo2fa,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final plataformaFinal = plataforma ?? ApiConstants.plataformaDetectada;
    _plataformaActual = plataformaFinal;
    await StorageService.guardarPlataforma(plataformaFinal);

    final request = LoginRequest(
      correo: correo.trim(),
      password: password,
      plataforma: _plataformaActual,
      metodo2fa: metodo2fa,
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
        _codigoOtpHint = null;
        _sesionActivaPrevia = loginData.sesionActivaPrevia;
        _plataformaPrevia = loginData.plataformaPrevia;
        _metodo2fa = loginData.metodo2fa;
        _requiereConfigurarTotp = loginData.requiereConfigurarTotp;
        _totpOtpAuthUri = loginData.totpOtpAuthUri;
        _totpSecretoManual = loginData.totpSecretoManual;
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

  Future<bool> verificar2fa(
    String codigoOtp, {
    bool forzarCierre = false,
    String? metodo2fa,
  }) async {
    if (_ticketTemporal2fa == null) {
      _errorMessage = "No hay una sesión 2FA en progreso.";
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final metodoSolicitado = (metodo2fa ?? _metodo2fa).trim().toUpperCase();
    final metodoActual = metodoSolicitado == 'EMAIL' ? 'EMAIL' : 'TOTP';
    final request = Verificar2faRequest(
      ticketTemporal: _ticketTemporal2fa!,
      codigoOtp: codigoOtp.trim(),
      forzarCierreSesion: forzarCierre,
      metodo2fa: metodoActual,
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
      _requiereConfigurarTotp = false;
      _totpOtpAuthUri = null;
      _totpSecretoManual = null;
      if (metodoActual != 'EMAIL') {
        _totpHabilitado = true;
      }
      _metodo2fa = 'TOTP';
      await cargarRolUsuario();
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

  Future<bool> reenviar2fa({String? metodo2fa}) async {
    if (_ticketTemporal2fa == null) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final metodoSolicitado =
        (metodo2fa ?? (_metodo2fa == 'EMAIL' ? 'EMAIL' : 'TOTP')).trim().toUpperCase();
    final metodoFinal = metodoSolicitado == 'EMAIL' ? 'EMAIL' : 'TOTP';

    final request = Reenviar2faRequest(
      ticketTemporal: _ticketTemporal2fa!,
      metodo2fa: metodoFinal,
    );
    final response = await _authService.reenviar2fa(request);
    _isLoading = false;

    if (response.isSuccess && response.datos != null) {
      final datos = response.datos!;
      _ticketTemporal2fa = datos.token;
      _codigoOtpHint = null;
      _metodo2fa = datos.metodo2fa;
      _requiereConfigurarTotp = datos.requiereConfigurarTotp;
      _totpOtpAuthUri = datos.totpOtpAuthUri;
      _totpSecretoManual = datos.totpSecretoManual;
      notifyListeners();
      return true;
    }

    _errorMessage = response.mensaje.isNotEmpty
        ? response.mensaje
        : "No fue posible cambiar o renovar el código de verificación.";
    notifyListeners();
    return false;
  }

  Future<void> cargarRolUsuario() async {
    final response = await _authService.obtenerMiUsuario();
    if (response.isSuccess && response.datos != null) {
      final datos = response.datos!;
      final rolRaw = datos['rol']?.toString().trim().toUpperCase();
      if (rolRaw != null && rolRaw.isNotEmpty) {
        _rolUsuario = rolRaw;
        await StorageService.guardarRol(rolRaw);
      }
      if (datos.containsKey('totpHabilitado')) {
        _totpHabilitado = datos['totpHabilitado'] == true;
      }
      final prefRaw = datos['metodo2faPreferido']?.toString().trim().toUpperCase();
      if (prefRaw == 'EMAIL' || prefRaw == 'TOTP') {
        _metodo2faPreferido = prefRaw!;
        await StorageService.guardarMetodo2faPreferido(prefRaw);
      }
      notifyListeners();
    }
  }

  Future<bool> actualizarMetodo2faPreferido(String metodo) async {
    final normalizado = metodo.trim().toUpperCase() == 'EMAIL' ? 'EMAIL' : 'TOTP';
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final response = await _authService.actualizarMetodo2faPreferido(normalizado);
    _isLoading = false;

    if (response.isSuccess) {
      _metodo2faPreferido = normalizado;
      await StorageService.guardarMetodo2faPreferido(normalizado);
      notifyListeners();
      return true;
    }

    _errorMessage = response.mensaje.isNotEmpty
        ? response.mensaje
        : "No fue posible actualizar tu método de verificación.";
    notifyListeners();
    return false;
  }

  Future<TotpSetupData?> iniciarReconfiguracionTotp(String passwordActual) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final response = await _authService.iniciarReconfiguracionTotp(passwordActual);
    _isLoading = false;

    if (response.isSuccess && response.datos != null) {
      notifyListeners();
      return response.datos;
    }

    _errorMessage = response.mensaje.isNotEmpty
        ? response.mensaje
        : "No fue posible iniciar la reconfiguración de la app autenticadora.";
    notifyListeners();
    return null;
  }

  Future<bool> confirmarReconfiguracionTotp(String codigoTotp) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final response = await _authService.confirmarReconfiguracionTotp(codigoTotp);
    _isLoading = false;

    if (response.isSuccess) {
      _totpHabilitado = true;
      notifyListeners();
      return true;
    }

    _errorMessage = response.mensaje.isNotEmpty
        ? response.mensaje
        : "Código inválido o expirado.";
    notifyListeners();
    return false;
  }

  Future<void> cargarPerfil() async {
    final response = await _authService.obtenerMiPerfil();
    if (response.isSuccess && response.datos != null) {
      _perfil = response.datos;
      notifyListeners();
    }
    await cargarRolUsuario();
  }

  Future<bool> actualizarPerfil(Map<String, dynamic> datos) async {
    _isLoading = true;
    _errorMessage = null;
    final correoPrevio = (_correoUsuario ?? _perfil?.correo ?? '').trim();
    notifyListeners();

    final response = await _authService.actualizarMiPerfil(datos);
    _isLoading = false;

    if (response.isSuccess && response.datos != null) {
      _perfil = response.datos;
      _correoUsuario = _perfil!.correo;
      await StorageService.guardarCorreo(_perfil!.correo);
      if (correoPrevio.isNotEmpty) {
        await StorageService.actualizarCorreoBiometricoSiCoincide(
          correoAnterior: correoPrevio,
          correoNuevo: _perfil!.correo,
        );
      }
      notifyListeners();
      return true;
    } else {
      _errorMessage = response.mensaje.isNotEmpty
          ? response.mensaje
          : "No fue posible actualizar el perfil.";
      notifyListeners();
      return false;
    }
  }

  Future<bool> cambiarPassword(String passwordActual, String passwordNueva) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final response = await _authService.actualizarPassword(
      passwordActual: passwordActual,
      passwordNueva: passwordNueva,
    );
    _isLoading = false;

    if (response.isSuccess) {
      final correoActual = (_correoUsuario ?? _perfil?.correo ?? '').trim();
      if (correoActual.isNotEmpty) {
        await StorageService.actualizarSecretBiometricoSiCoincide(
          correo: correoActual,
          passwordNueva: passwordNueva,
        );
      }
      notifyListeners();
      return true;
    } else {
      _errorMessage = response.mensaje.isNotEmpty
          ? response.mensaje
          : "No fue posible cambiar la contraseña.";
      notifyListeners();
      return false;
    }
  }

  Future<bool> solicitarCodigoRecuperacion(String correo) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final response = await _authService.solicitarCodigoRecuperacion(correo);
    _isLoading = false;

    if (response.isSuccess) {
      notifyListeners();
      return true;
    } else {
      _errorMessage = response.mensaje.isNotEmpty
          ? response.mensaje
          : "No fue posible enviar el código de recuperación.";
      notifyListeners();
      return false;
    }
  }

  Future<bool> restablecerPasswordConCodigo({
    required String correo,
    required String codigoOtp,
    required String passwordNueva,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final response = await _authService.restablecerPasswordConCodigo(
      correo: correo,
      codigoOtp: codigoOtp,
      passwordNueva: passwordNueva,
    );
    _isLoading = false;

    if (response.isSuccess) {
      await StorageService.actualizarSecretBiometricoSiCoincide(
        correo: correo,
        passwordNueva: passwordNueva,
      );
      notifyListeners();
      return true;
    } else {
      _errorMessage = response.mensaje.isNotEmpty
          ? response.mensaje
          : "No fue posible restablecer la contraseña.";
      notifyListeners();
      return false;
    }
  }

  Future<bool> desactivarCuenta() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final response = await _authService.desactivarMiCuenta();
    _isLoading = false;

    if (response.isSuccess) {
      await StorageService.desactivarBiometria();
      _isAuthenticated = false;
      _requiere2fa = false;
      _ticketTemporal2fa = null;
      _correoUsuario = null;
      _rolUsuario = 'ROLE_USER';
      _totpHabilitado = false;
      _metodo2fa = 'TOTP';
      _requiereConfigurarTotp = false;
      _totpOtpAuthUri = null;
      _totpSecretoManual = null;
      _perfil = null;
      notifyListeners();
      return true;
    } else {
      _errorMessage = response.mensaje.isNotEmpty
          ? response.mensaje
          : "No fue posible desactivar la cuenta.";
      notifyListeners();
      return false;
    }
  }

  Future<void> cerrarSesion() async {
    _isLoading = true;
    notifyListeners();

    await _authService.logout();

    _isAuthenticated = false;
    _requiere2fa = false;
    _ticketTemporal2fa = null;
    _codigoOtpHint = null;
    _sesionActivaPrevia = false;
    _plataformaPrevia = null;
    _metodo2fa = 'TOTP';
    _requiereConfigurarTotp = false;
    _totpOtpAuthUri = null;
    _totpSecretoManual = null;
    _correoUsuario = null;
    _rolUsuario = 'ROLE_USER';
    _totpHabilitado = false;
    _perfil = null;
    _isLoading = false;
    notifyListeners();
  }

  void forzarExpulsion(String mensaje) {
    _isAuthenticated = false;
    _requiere2fa = false;
    _ticketTemporal2fa = null;
    _codigoOtpHint = null;
    _sesionActivaPrevia = false;
    _plataformaPrevia = null;
    _metodo2fa = 'TOTP';
    _requiereConfigurarTotp = false;
    _totpOtpAuthUri = null;
    _totpSecretoManual = null;
    _rolUsuario = 'ROLE_USER';
    _totpHabilitado = false;
    _perfil = null;
    _errorMessage = mensaje;
    notifyListeners();
  }

  Future<Map<String, dynamic>?> verificarDisponibilidadRegistro({
    String? correo,
    String? curp,
    String? rfc,
  }) async {
    final response = await _authService.verificarDisponibilidadRegistro(
      correo: correo,
      curp: curp,
      rfc: rfc,
    );
    if (response.isSuccess && response.datos != null) {
      return response.datos;
    }
    return null;
  }

  Future<GenericResponse<Map<String, dynamic>>> registrarCliente(Map<String, dynamic> datos) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final response = await _authService.registrarCliente(datos);
    _isLoading = false;

    if (!response.isSuccess) {
      _errorMessage = response.mensaje.isNotEmpty ? response.mensaje : "Error al registrar cliente.";
    }
    notifyListeners();
    return response;
  }
}
