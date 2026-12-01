/// Catálogo de rangos salariales mensuales en MXN para registro y perfil.
class RangoSalario {
  final String etiqueta;
  final double valorRepresentativo;
  final double minimo;
  final double? maximo;

  const RangoSalario({
    required this.etiqueta,
    required this.valorRepresentativo,
    required this.minimo,
    this.maximo,
  });

  bool contiene(double monto) {
    if (monto < minimo) return false;
    final max = maximo;
    return max == null || monto <= max;
  }
}

/// Rangos de ingreso mensual disponibles en la aplicación.
class RangosSalario {
  RangosSalario._();

  static const List<RangoSalario> opciones = [
    RangoSalario(
      etiqueta: 'Menos de \$5,000 MXN',
      valorRepresentativo: 4000.0,
      minimo: 0.0,
      maximo: 4999.99,
    ),
    RangoSalario(
      etiqueta: '\$5,000 - \$10,000 MXN',
      valorRepresentativo: 7500.0,
      minimo: 5000.0,
      maximo: 10000.0,
    ),
    RangoSalario(
      etiqueta: '\$10,001 - \$15,000 MXN',
      valorRepresentativo: 12500.0,
      minimo: 10000.01,
      maximo: 15000.0,
    ),
    RangoSalario(
      etiqueta: '\$15,001 - \$25,000 MXN',
      valorRepresentativo: 20000.0,
      minimo: 15000.01,
      maximo: 25000.0,
    ),
    RangoSalario(
      etiqueta: '\$25,001 - \$40,000 MXN',
      valorRepresentativo: 32500.0,
      minimo: 25000.01,
      maximo: 40000.0,
    ),
    RangoSalario(
      etiqueta: '\$40,001 - \$60,000 MXN',
      valorRepresentativo: 50000.0,
      minimo: 40000.01,
      maximo: 60000.0,
    ),
    RangoSalario(
      etiqueta: '\$60,001 - \$100,000 MXN',
      valorRepresentativo: 80000.0,
      minimo: 60000.01,
      maximo: 100000.0,
    ),
    RangoSalario(
      etiqueta: 'Más de \$100,000 MXN',
      valorRepresentativo: 120000.0,
      minimo: 100000.01,
      maximo: null,
    ),
  ];

  /// Mapea un ingreso mensual guardado a uno de los valores representativos del combo.
  static double? resolverValorParaMonto(double? monto) {
    if (monto == null || monto <= 0) return null;
    for (final rango in opciones) {
      if (rango.valorRepresentativo == monto || rango.contiene(monto)) {
        return rango.valorRepresentativo;
      }
    }
    return opciones.last.valorRepresentativo;
  }

  /// Devuelve la etiqueta legible del rango salarial correspondiente a [monto].
  static String etiquetaDeMonto(double monto) {
    if (monto <= 0) return 'No especificado';
    for (final rango in opciones) {
      if (rango.valorRepresentativo == monto || rango.contiene(monto)) {
        return rango.etiqueta;
      }
    }
    return opciones.last.etiqueta;
  }
}
