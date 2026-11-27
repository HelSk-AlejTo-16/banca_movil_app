import 'package:flutter/services.dart';

/// Validadores y formateadores de seguridad para prevenir inyecciones (SQLi, XSS, SSTI, CRLF)
/// y desbordamientos de entrada en los formularios de Login, Registro y Recuperación.
class InputSecurityValidator {
  InputSecurityValidator._();

  static final RegExp _emailEstricto = RegExp(
    r'^[A-Za-z0-9._%+-]{1,64}@[A-Za-z0-9.-]{1,185}\.[A-Za-z]{2,24}$',
  );

  static final RegExp _caracteresPeligrosos = RegExp(
    r'''[<>"';`\\{}\[\]\$*=|^~\r\n\x00-\x1F\x7F]''',
  );

  static final RegExp _secuenciasInyeccion = RegExp(
    r'(--|/\*|\*/|\b(union\s+(all\s+)?select|drop\s+(table|database)|insert\s+into|delete\s+from|xp_cmdshell|pg_sleep|waitfor\s+delay|javascript:|vbscript:|onerror|onload)\b)',
    caseSensitive: false,
  );

  static final RegExp _numeroDomicilioValido = RegExp(
    r'^[a-zA-Z0-9ÁÉÍÓÚáéíóúÑñÜü #./-]{1,20}$',
  );

  /// Formateadores de entrada para campos de correo electrónico.
  static List<TextInputFormatter> get emailFormatters => [
        FilteringTextInputFormatter.deny(
          RegExp(r'''[\s<>"';`\\{}\[\]\$*=|^~\x00-\x1F\x7F]'''),
        ),
        LengthLimitingTextInputFormatter(100),
      ];

  /// Formateadores para nombres y apellidos (solo letras hispanas y espacios).
  static List<TextInputFormatter> soloLetrasFormatters(int maxLength) => [
        FilteringTextInputFormatter.allow(
          RegExp(r'[a-zA-ZÁÉÍÓÚáéíóúÑñÜü ]'),
        ),
        LengthLimitingTextInputFormatter(maxLength),
      ];

  /// Formateadores para CURP y RFC.
  static List<TextInputFormatter> alnumFiscalFormatters(int maxLength) => [
        FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9Ññ&]')),
        LengthLimitingTextInputFormatter(maxLength),
      ];

  /// Formateadores para textos generales seguros (calle, ocupación, empresa).
  static List<TextInputFormatter> textoSeguroFormatters(int maxLength) => [
        FilteringTextInputFormatter.deny(_caracteresPeligrosos),
        LengthLimitingTextInputFormatter(maxLength),
      ];

  static final RegExp _codigoPostalInternacional = RegExp(
    r'^[A-Za-z0-9][A-Za-z0-9 -]{1,10}[A-Za-z0-9]$',
  );

  /// Formateadores para número exterior / interior.
  static List<TextInputFormatter> get numeroDomicilioFormatters => [
        FilteringTextInputFormatter.allow(
          RegExp(r'[a-zA-Z0-9ÁÉÍÓÚáéíóúÑñÜü #./-]'),
        ),
        LengthLimitingTextInputFormatter(20),
      ];

  /// Formateadores para código postal (México: 5 dígitos; otros países: alfanumérico seguro).
  static List<TextInputFormatter> codigoPostalFormatters({required bool esMexico}) =>
      esMexico
          ? [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(5),
            ]
          : [
              FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9 -]')),
              LengthLimitingTextInputFormatter(12),
            ];

  /// Valida código postal según el país seleccionado.
  static String? validarCodigoPostal(String? val, {required bool esMexico}) {
    final limpio = limpiar(val ?? '');
    if (limpio.isEmpty) {
      return "El código postal es obligatorio";
    }
    if (contieneInyeccion(limpio)) {
      return "El código postal contiene caracteres no permitidos";
    }
    if (esMexico) {
      if (!RegExp(r'^\d{5}$').hasMatch(limpio)) {
        return "Debe contener exactamente 5 dígitos";
      }
      return null;
    }
    if (!_codigoPostalInternacional.hasMatch(limpio)) {
      return "Ingresa un código postal válido (3 a 12 caracteres)";
    }
    return null;
  }

  /// Formateadores para montos decimales.
  static List<TextInputFormatter> get montoDecimalFormatters => [
        FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
        LengthLimitingTextInputFormatter(14),
      ];

  /// Limpia controles invisibles y colapsa espacios múltiples antes de enviar al API.
  static String limpiar(String valor) {
    final sinControl = valor.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '');
    return sinControl.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Detecta si el texto contiene metacaracteres o palabras clave de inyección.
  static bool contieneInyeccion(String valor) {
    if (valor.isEmpty) return false;
    return _caracteresPeligrosos.hasMatch(valor) ||
        _secuenciasInyeccion.hasMatch(valor);
  }

  /// Valida estrictamente un correo electrónico contra formatos inválidos e inyección.
  static String? validarCorreoSeguro(String? val) {
    final limpio = val?.trim() ?? '';
    if (limpio.isEmpty) return "El correo electrónico es obligatorio";
    if (limpio.length > 100) return "El correo no puede exceder 100 caracteres";
    if (contieneInyeccion(limpio) || !_emailEstricto.hasMatch(limpio)) {
      return "Ingresa un correo electrónico válido y sin caracteres especiales prohibidos";
    }
    return null;
  }

  /// Valida textos como calle, ocupación y empresa contra inyecciones SQL/XSS.
  static String? validarTextoSeguro(
    String? val,
    String etiqueta, {
    int min = 2,
    int max = 100,
    bool obligatorio = true,
  }) {
    final limpio = limpiar(val ?? '');
    if (limpio.isEmpty) {
      return obligatorio ? "$etiqueta es obligatorio" : null;
    }
    if (limpio.length < min) {
      return "$etiqueta debe tener al menos $min caracteres";
    }
    if (limpio.length > max) {
      return "$etiqueta no puede exceder $max caracteres";
    }
    if (contieneInyeccion(limpio)) {
      return "$etiqueta contiene caracteres o secuencias no permitidas";
    }
    return null;
  }

  /// Valida número exterior o interior del domicilio.
  static String? validarNumeroDomicilio(
    String? val,
    String etiqueta, {
    bool obligatorio = true,
  }) {
    final limpio = limpiar(val ?? '');
    if (limpio.isEmpty) {
      return obligatorio ? "$etiqueta es obligatorio" : null;
    }
    if (contieneInyeccion(limpio) || !_numeroDomicilioValido.hasMatch(limpio)) {
      return "$etiqueta contiene caracteres no permitidos";
    }
    return null;
  }
}
