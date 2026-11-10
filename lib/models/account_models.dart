class CuentaBancaria {
  final String idBancaria;
  final String numeroCuenta;
  final String clabe;
  final double saldo;
  final bool activa;

  CuentaBancaria({
    required this.idBancaria,
    required this.numeroCuenta,
    required this.clabe,
    required this.saldo,
    required this.activa,
  });

  factory CuentaBancaria.fromJson(Map<String, dynamic> json) {
    return CuentaBancaria(
      idBancaria: json['idBancaria']?.toString() ?? json['idCuenta']?.toString() ?? '',
      numeroCuenta: json['numeroCuenta']?.toString() ?? '',
      clabe: json['clabe']?.toString() ?? '',
      saldo: (json['saldo'] is num) ? (json['saldo'] as num).toDouble() : double.tryParse(json['saldo']?.toString() ?? '0.0') ?? 0.0,
      activa: json['activa'] == true,
    );
  }
}
