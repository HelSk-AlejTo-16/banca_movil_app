class CurpRfcValidator {
  static final RegExp _curpRegex = RegExp(
    r'^[A-Z][AEIOUX][A-Z]{2}\d{2}(0[1-9]|1[0-2])(0[1-9]|[12]\d|3[01])[HM](AS|BC|BS|CC|CL|CM|CS|CH|DF|DG|GT|GR|HG|JC|MC|MN|MS|NT|NL|OC|PL|QT|QR|SP|SL|SR|TC|TS|TL|VZ|YN|ZS|NE)[B-DF-HJ-NP-TV-Z]{3}[A-Z0-9]\d$',
  );

  static final RegExp _rfcRegex = RegExp(
    r'^(?:[A-ZÑ&]{3}\d{6}[A-Z0-9]{3}|[A-ZÑ&]{4}\d{6}[A-Z0-9]{3})$',
  );

  static String? validarCurp(
    String? curp,
    DateTime? fechaNacimiento,
    String sexo,
  ) {
    if (curp == null || curp.trim().isEmpty) {
      return "La CURP es obligatoria";
    }
    final valor = curp.trim().toUpperCase();
    if (valor.length != 18) {
      return "La CURP debe tener exactamente 18 caracteres";
    }
    if (!_curpRegex.hasMatch(valor)) {
      return "La CURP no tiene un formato válido";
    }

    if (fechaNacimiento != null) {
      final fechaEsperada = _formatearYyMmDd(fechaNacimiento);
      if (valor.substring(4, 10) != fechaEsperada) {
        return "La fecha en la CURP (${valor.substring(4, 10)}) no coincide con la fecha de nacimiento ($fechaEsperada)";
      }
    }

    if (sexo == 'M' && valor[10] != 'H') {
      return "El sexo en la CURP debe ser 'H' para Masculino";
    }
    if (sexo == 'F' && valor[10] != 'M') {
      return "El sexo en la CURP debe ser 'M' para Femenino";
    }

    int suma = 0;
    for (int i = 0; i < 17; i++) {
      final v = _valorCaracterCurp(valor[i]);
      if (v < 0) {
        return "La CURP contiene un carácter no reconocido en la posición ${i + 1}";
      }
      suma += v * (18 - i);
    }
    final digitoVerificador = (10 - (suma % 10)) % 10;
    if (valor[17] != digitoVerificador.toString()) {
      return "El dígito verificador de la CURP no es válido (esperado: $digitoVerificador)";
    }

    return null;
  }

  static String? validarRfc(String? rfc, DateTime? fechaNacimiento) {
    if (rfc == null || rfc.trim().isEmpty) {
      return "El RFC es obligatorio";
    }
    final valor = rfc.trim().toUpperCase();
    if (!_rfcRegex.hasMatch(valor)) {
      return "El RFC debe tener 12 o 13 caracteres con formato válido";
    }
    if (fechaNacimiento != null) {
      final inicioFecha = valor.length == 13 ? 4 : 3;
      final fechaEnRfc = valor.substring(inicioFecha, inicioFecha + 6);
      final fechaEsperada = _formatearYyMmDd(fechaNacimiento);
      if (fechaEnRfc != fechaEsperada) {
        return "La fecha en el RFC ($fechaEnRfc) no coincide con la fecha de nacimiento ($fechaEsperada)";
      }
    }
    return null;
  }

  static String generarCurpValida({
    required String nombre,
    required String apellidoPaterno,
    String? apellidoMaterno,
    required DateTime fechaNacimiento,
    required String sexo,
    String claveEstado = "DF",
  }) {
    final pat = _normalizarParaClave(apellidoPaterno);
    final mat = _normalizarParaClave(apellidoMaterno ?? "");
    final nom = _normalizarNombreParaClave(nombre);

    final c1 = pat.isNotEmpty ? pat[0] : 'X';
    final c2 = _primeraVocalInterna(pat);
    final c3 = mat.isNotEmpty ? mat[0] : 'X';
    final c4 = nom.isNotEmpty ? nom[0] : 'X';

    final fecha = _formatearYyMmDd(fechaNacimiento);
    final sexoLetra = sexo == 'F' ? 'M' : 'H';
    final estado = claveEstado.length == 2 ? claveEstado.toUpperCase() : 'DF';

    final c14 = _primeraConsonanteInterna(pat);
    final c15 = mat.isNotEmpty ? _primeraConsonanteInterna(mat) : 'X';
    final c16 = _primeraConsonanteInterna(nom);
    final c17 = fechaNacimiento.year < 2000 ? '0' : 'A';

    String base17 = '$c1$c2$c3$c4$fecha$sexoLetra$estado$c14$c15$c16$c17';
    base17 = _evitarPalabraInconveniente(base17);

    int suma = 0;
    for (int i = 0; i < 17; i++) {
      final v = _valorCaracterCurp(base17[i]);
      suma += (v < 0 ? 0 : v) * (18 - i);
    }
    final digito = (10 - (suma % 10)) % 10;
    return '$base17$digito';
  }

  static String generarBaseRfc10({
    required String nombre,
    required String apellidoPaterno,
    String? apellidoMaterno,
    required DateTime fechaNacimiento,
  }) {
    final pat = _normalizarParaClave(apellidoPaterno);
    final mat = _normalizarParaClave(apellidoMaterno ?? "");
    final nom = _normalizarNombreParaClave(nombre);

    final c1 = pat.isNotEmpty ? pat[0] : 'X';
    final c2 = _primeraVocalInterna(pat);
    final c3 = mat.isNotEmpty ? mat[0] : 'X';
    final c4 = nom.isNotEmpty ? nom[0] : 'X';

    final fecha = _formatearYyMmDd(fechaNacimiento);
    final base4 = _evitarPalabraInconveniente('$c1$c2$c3$c4').substring(0, 4);
    return '$base4$fecha';
  }

  static String generarRfcValido({
    required String nombre,
    required String apellidoPaterno,
    String? apellidoMaterno,
    required DateTime fechaNacimiento,
  }) {
    final base10 = generarBaseRfc10(
      nombre: nombre,
      apellidoPaterno: apellidoPaterno,
      apellidoMaterno: apellidoMaterno,
      fechaNacimiento: fechaNacimiento,
    );
    return '${base10}H1A';
  }

  static List<String> obtenerRequisitosPasswordFaltantes(String password) {
    final faltantes = <String>[];
    if (password.length < 8) {
      faltantes.add("Al menos 8 caracteres");
    }
    if (password.length > 12) {
      faltantes.add("Máximo 12 caracteres");
    }
    if (!RegExp(r'[A-ZÁÉÍÓÚÜÑ]').hasMatch(password)) {
      faltantes.add("Una letra mayúscula");
    }
    if (!RegExp(r'[a-záéíóúüñ]').hasMatch(password)) {
      faltantes.add("Una letra minúscula");
    }
    if (!RegExp(r'\d').hasMatch(password)) {
      faltantes.add("Un número");
    }
    if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=/\\\[\];~`]').hasMatch(password)) {
      faltantes.add("Un carácter especial (ej. !@#\$%)");
    }
    return faltantes;
  }

  static String _formatearYyMmDd(DateTime fecha) {
    final yy = (fecha.year % 100).toString().padLeft(2, '0');
    final mm = fecha.month.toString().padLeft(2, '0');
    final dd = fecha.day.toString().padLeft(2, '0');
    return '$yy$mm$dd';
  }

  static int _valorCaracterCurp(String ch) {
    final code = ch.codeUnitAt(0);
    if (code >= 48 && code <= 57) return code - 48; // 0-9
    if (code >= 65 && code <= 78) return code - 65 + 10; // A-N
    if (ch == 'Ñ') return 24;
    if (code >= 79 && code <= 90) return code - 65 + 11; // O-Z
    return -1;
  }

  static String _normalizarParaClave(String texto) {
    var s = texto.trim().toUpperCase();
    const reemplazos = {
      'Á': 'A',
      'É': 'E',
      'Í': 'I',
      'Ó': 'O',
      'Ú': 'U',
      'Ü': 'U',
      'Ñ': 'X',
    };
    reemplazos.forEach((k, v) => s = s.replaceAll(k, v));
    s = s.replaceAll(RegExp(r'[^A-Z ]'), '');
    final partes = s.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (partes.isEmpty) return "";
    const ignorar = {'DE', 'DEL', 'LA', 'LAS', 'LOS', 'Y', 'DA', 'DAS', 'DO', 'DOS', 'MC', 'MAC', 'VAN', 'VON'};
    for (final p in partes) {
      if (!ignorar.contains(p)) return p;
    }
    return partes.first;
  }

  static String _normalizarNombreParaClave(String nombre) {
    final partes = nombre.trim().toUpperCase().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (partes.length > 1 && (partes[0] == 'JOSE' || partes[0] == 'JOSÉ' || partes[0] == 'MARIA' || partes[0] == 'MARÍA')) {
      return _normalizarParaClave(partes[1]);
    }
    return _normalizarParaClave(nombre);
  }

  static String _primeraVocalInterna(String palabra) {
    for (int i = 1; i < palabra.length; i++) {
      if ('AEIOU'.contains(palabra[i])) {
        return palabra[i];
      }
    }
    return 'X';
  }

  static String _primeraConsonanteInterna(String palabra) {
    for (int i = 1; i < palabra.length; i++) {
      final ch = palabra[i];
      if (!'AEIOU'.contains(ch) && RegExp(r'[B-DF-HJ-NP-TV-Z]').hasMatch(ch)) {
        return ch;
      }
    }
    return 'X';
  }

  static String _evitarPalabraInconveniente(String clave) {
    const prohibidas = {
      'BACA', 'BAKA', 'BUEI', 'BUEY', 'CACA', 'CACO', 'CAGA', 'CAGO', 'CAKA', 'CAKO',
      'COGE', 'COGI', 'COJA', 'COJE', 'COJI', 'COJO', 'COLA', 'CULO', 'FALO', 'FETO',
      'GETA', 'GUEI', 'GUEY', 'JETA', 'JOTO', 'KACA', 'KACO', 'KAGA', 'KAGO', 'KAKA',
      'KAKO', 'KOGE', 'KOGI', 'KOJA', 'KOJE', 'KOJI', 'KOJO', 'KOLA', 'KULO', 'LILO',
      'LOCA', 'LOCO', 'LOKA', 'LOKO', 'MAME', 'MAMO', 'MEAR', 'MEAS', 'MEON', 'MIAR',
      'MION', 'MOCO', 'MOKO', 'MULA', 'MULO', 'NACA', 'NACO', 'PEDA', 'PEDO', 'PENE',
      'PIPI', 'PITO', 'POPO', 'PUTA', 'PUTO', 'QULO', 'RATA', 'ROBA', 'ROBE', 'ROBO',
      'RUIN', 'SENO', 'TETA', 'VACA', 'VAGA', 'VAGO', 'VAKA', 'VUEI', 'VUEY', 'WUEI', 'WUEY'
    };
    if (clave.length >= 4 && prohibidas.contains(clave.substring(0, 4))) {
      return '${clave[0]}X${clave.substring(2)}';
    }
    return clave;
  }
}
