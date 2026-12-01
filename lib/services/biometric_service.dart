import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Servicio de autenticación biométrica nativa (Face ID / Reconocimiento Facial / Huella)
/// para dispositivos móviles. En Web no expone biometría nativa.
class BiometricService {
  BiometricService._();

  static final LocalAuthentication _auth = LocalAuthentication();

  /// Evita que el observador de ciclo de vida vuelva a bloquear la app mientras
  /// el diálogo biométrico nativo del sistema operativo está abierto.
  static bool autenticacionEnCurso = false;

  /// Marca de tiempo de la última verificación biométrica exitosa para evitar bucles al reanudar.
  static DateTime? ultimaAutenticacionExitosa;

  static Future<bool> estaDisponibleEnDispositivo() async {
    if (kIsWeb) return false;
    try {
      final soportado = await _auth.isDeviceSupported();
      if (!soportado) return false;
      final puedeUsar = await _auth.canCheckBiometrics;
      if (!puedeUsar) return false;
      final tipos = await _auth.getAvailableBiometrics();
      return tipos.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<List<BiometricType>> obtenerTiposDisponibles() async {
    if (kIsWeb) return const [];
    try {
      return await _auth.getAvailableBiometrics();
    } catch (_) {
      return const [];
    }
  }

  static Future<String> obtenerEtiquetaBiometria() async {
    final tipos = await obtenerTiposDisponibles();
    if (tipos.contains(BiometricType.face)) {
      return 'Reconocimiento Facial';
    }
    return 'Rostro / Biometría';
  }

  static Future<({bool autenticado, String? mensajeError})> autenticar({
    required String motivo,
  }) async {
    if (kIsWeb) {
      return (
        autenticado: false,
        mensajeError: 'La autenticación biométrica solo está disponible en dispositivos móviles.',
      );
    }

    autenticacionEnCurso = true;
    try {
      final ok = await _auth.authenticate(
        localizedReason: motivo,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );
      if (ok) {
        ultimaAutenticacionExitosa = DateTime.now();
        return (autenticado: true, mensajeError: null);
      }
      return (autenticado: false, mensajeError: null);
    } on PlatformException catch (e) {
      return (
        autenticado: false,
        mensajeError: _traducirErrorPlataforma(e.code),
      );
    } catch (_) {
      return (
        autenticado: false,
        mensajeError: 'No fue posible iniciar la verificación biométrica en este dispositivo.',
      );
    } finally {
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        autenticacionEnCurso = false;
      });
    }
  }

  static String? _traducirErrorPlataforma(String code) {
    switch (code) {
      case 'NotEnrolled':
        return 'No tienes un rostro o huella registrados en la configuración de seguridad de tu teléfono.';
      case 'PasscodeNotSet':
        return 'Configura primero un PIN o patrón de desbloqueo en tu dispositivo para usar biometría.';
      case 'NotAvailable':
        return 'La verificación facial o biométrica no está disponible en este momento en tu dispositivo.';
      case 'LockedOut':
        return 'Demasiados intentos biométricos fallidos. Espera unos segundos o usa tu contraseña.';
      case 'PermanentlyLockedOut':
        return 'La biometría se bloqueó por seguridad del sistema. Desbloquea tu teléfono o usa tu contraseña.';
      default:
        return 'No se pudo completar la verificación biométrica. Usa tu contraseña para continuar.';
    }
  }
}
