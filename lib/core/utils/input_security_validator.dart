import 'package:flutter/services.dart';

/// Bloquea espacios al inicio y colapsa múltiples espacios consecutivos en uno solo.
class SingleSpaceInputFormatter extends TextInputFormatter {
  const SingleSpaceInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final original = newValue.text;
    if (original.isEmpty) return newValue;

    final buffer = StringBuffer();
    var nuevoCursor = newValue.selection.end;
    final cursorOriginal = newValue.selection.end;
    var espacioPrevio = false;

    for (var i = 0; i < original.length; i++) {
      final ch = original[i];
      if (ch == ' ') {
        if (buffer.isEmpty || espacioPrevio) {
          if (i < cursorOriginal) {
            nuevoCursor--;
          }
          continue;
        }
        espacioPrevio = true;
      } else {
        espacioPrevio = false;
      }
      buffer.write(ch);
    }

    final formateado = buffer.toString();
    if (formateado == original) {
      return newValue;
    }

    final offsetSeguro = nuevoCursor.clamp(0, formateado.length);
    return TextEditingValue(
      text: formateado,
      selection: TextSelection.collapsed(offset: offsetSeguro),
    );
  }
}

/// Permite únicamente montos numéricos decimales válidos (solo dígitos y un punto con hasta 2 decimales).
class DecimalAmountInputFormatter extends TextInputFormatter {
  const DecimalAmountInputFormatter();

  static final RegExp _montoParcialValido = RegExp(r'^\d{1,10}(\.\d{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final texto = newValue.text;
    if (texto.isEmpty) return newValue;
    if (_montoParcialValido.hasMatch(texto)) {
      return newValue;
    }
    return oldValue;
  }
}

/// Validadores y formateadores de seguridad para prevenir inyecciones (SQLi, XSS, SSTI, CRLF)
/// y desbordamientos de entrada en los formularios de Login, Registro y Recuperación.
class InputSecurityValidator {
  InputSecurityValidator._();

  static final RegExp _emailEstricto = RegExp(
    r'^[A-Za-z0-9._%+-]{1,64}@[A-Za-z0-9.-]{1,185}\.[A-Za-z]{2,24}$',
  );

  static final RegExp _soloLetrasEstricto = RegExp(
    r'^[a-zA-ZÁÉÍÓÚáéíóúÑñÜü]+(?: [a-zA-ZÁÉÍÓÚáéíóúÑñÜü]+)*$',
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

  /// Formateadores para nombres y apellidos (solo letras hispanas y un solo espacio entre palabras).
  static List<TextInputFormatter> soloLetrasFormatters(int maxLength) => [
        FilteringTextInputFormatter.allow(
          RegExp(r'[a-zA-ZÁÉÍÓÚáéíóúÑñÜü ]'),
        ),
        const SingleSpaceInputFormatter(),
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
        const SingleSpaceInputFormatter(),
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
        const SingleSpaceInputFormatter(),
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
              const SingleSpaceInputFormatter(),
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
        const DecimalAmountInputFormatter(),
        LengthLimitingTextInputFormatter(14),
      ];

  /// Formateadores para referencias o números de contrato de servicios.
  static List<TextInputFormatter> get referenciaServicioFormatters => [
        FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9 .\-/_#]')),
        const SingleSpaceInputFormatter(),
        LengthLimitingTextInputFormatter(50),
      ];

  /// Valida un monto monetario positivo con máximo 2 decimales y rango seguro.
  static String? validarMontoSeguro(
    String? val, {
    double min = 0.01,
    double max = 99999999.99,
  }) {
    final limpio = (val ?? '').trim();
    if (limpio.isEmpty) {
      return "El monto es obligatorio";
    }
    if (!RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(limpio)) {
      return "Ingresa un monto válido (máximo 2 decimales)";
    }
    final monto = double.tryParse(limpio);
    if (monto == null || monto < min) {
      return "El monto debe ser al menos \$${min.toStringAsFixed(2)}";
    }
    if (monto > max) {
      return "El monto supera el límite permitido";
    }
    return null;
  }

  /// Valida referencias de pago de servicios contra longitud inválida o inyecciones.
  static String? validarReferenciaServicio(String? val) {
    final limpio = limpiar(val ?? '');
    if (limpio.isEmpty) {
      return "La referencia del servicio es obligatoria";
    }
    if (limpio.length < 4) {
      return "La referencia debe tener al menos 4 caracteres";
    }
    if (limpio.length > 50) {
      return "La referencia no puede exceder 50 caracteres";
    }
    if (contieneInyeccion(limpio) ||
        !RegExp(r'^[A-Za-z0-9 ./_#-]{4,50}$').hasMatch(limpio)) {
      return "La referencia contiene caracteres no permitidos";
    }
    return null;
  }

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

  /// Valida nombres y apellidos permitiendo únicamente letras hispanas y un solo espacio entre palabras.
  static String? validarSoloLetras(
    String? val,
    String campo, {
    int min = 3,
    int max = 50,
    bool obligatorio = true,
  }) {
    final sinControl = (val ?? '').replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '');
    final limpio = sinControl.trim();
    if (limpio.isEmpty) {
      return obligatorio ? "El $campo es obligatorio" : null;
    }
    if (RegExp(r' {2,}').hasMatch(limpio)) {
      return "El $campo solo debe tener un espacio entre palabras";
    }
    if (limpio.length < min) {
      return "El $campo debe tener al menos $min caracteres";
    }
    if (limpio.length > max) {
      return "El $campo no puede exceder $max caracteres";
    }
    if (!_soloLetrasEstricto.hasMatch(limpio)) {
      return "El $campo solo puede contener letras";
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
