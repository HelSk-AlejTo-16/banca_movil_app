import 'package:intl/intl.dart';

class Formatters {
  static final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'es_MX',
    symbol: r'$',
    decimalDigits: 2,
  );

  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy HH:mm', 'es_MX');

  static String formatearMoneda(num? monto) {
    if (monto == null) return r'$0.00';
    return _currencyFormat.format(monto);
  }

  static String formatearFecha(dynamic fecha) {
    if (fecha == null) return '--/--/----';
    try {
      if (fecha is DateTime) {
        return _dateFormat.format(fecha.toLocal());
      }
      DateTime dt = DateTime.parse(fecha.toString());
      return _dateFormat.format(dt.toLocal());
    } catch (_) {
      return fecha.toString();
    }
  }

  static String enmascararCuenta(String? cuenta) {
    if (cuenta == null || cuenta.length < 4) return cuenta ?? '****';
    String ultimos = cuenta.substring(cuenta.length - 4);
    return '•••• •••• •••• $ultimos';
  }

  static String enmascararReferencia(String? ref) {
    if (ref == null || ref.length <= 4) return ref ?? '';
    if (ref.length == 10) {
      // Teléfono: 55******78
      return '${ref.substring(0, 2)}******${ref.substring(8)}';
    }
    return '${ref.substring(0, 3)}••••${ref.substring(ref.length - 3)}';
  }
}
