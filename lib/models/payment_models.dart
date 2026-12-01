class PagoServicioRequest {
  final String numCuenta;
  final String pinAutorizacion;
  final String idServicio;
  final String idProducto;
  final String referencia;
  final double monto;

  PagoServicioRequest({
    required this.numCuenta,
    required this.pinAutorizacion,
    required this.idServicio,
    required this.idProducto,
    required this.referencia,
    required this.monto,
  });

  Map<String, dynamic> toJson() => {
        'numCuenta': numCuenta,
        'pinAutorizacion': pinAutorizacion,
        'idServicio': idServicio,
        'idProducto': idProducto,
        'referencia': referencia,
        'monto': monto,
      };
}

class RecargaRequest {
  final String numCuenta;
  final String pinAutorizacion;
  final String idServicio;
  final String idProducto;
  final String telefono;
  final double monto;

  RecargaRequest({
    required this.numCuenta,
    required this.pinAutorizacion,
    required this.idServicio,
    required this.idProducto,
    required this.telefono,
    required this.monto,
  });

  Map<String, dynamic> toJson() => {
        'numCuenta': numCuenta,
        'pinAutorizacion': pinAutorizacion,
        'idServicio': idServicio,
        'idProducto': idProducto,
        'telefono': telefono,
        'monto': monto,
      };
}

class PagoResponse {
  final String idPago;
  final String numCuenta;
  final String idServicio;
  final String idProducto;
  final String nombreServicio;
  final String nombreProducto;
  final String referencia;
  final double monto;
  final String upc;
  final String estado;
  final String? folioAutorizacion;
  final String? folioTransaccionGp;
  final double? saldoRestante;
  final String? mensaje;
  final String? creadoEn;
  final String? legend;

  PagoResponse({
    required this.idPago,
    required this.numCuenta,
    required this.idServicio,
    required this.idProducto,
    required this.nombreServicio,
    required this.nombreProducto,
    required this.referencia,
    required this.monto,
    required this.upc,
    required this.estado,
    this.folioAutorizacion,
    this.folioTransaccionGp,
    this.saldoRestante,
    this.mensaje,
    this.creadoEn,
    this.legend,
  });

  bool get esExitoso => estado.toUpperCase() == "EXITOSO";
  bool get esPendienteConciliacion => estado.toUpperCase() == "PENDIENTE_CONCILIACION";

  factory PagoResponse.fromJson(Map<String, dynamic> json) {
    final legendLimpia = json['legend']?.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    return PagoResponse(
      idPago: json['idPago']?.toString() ?? '',
      numCuenta: json['numeroCuenta']?.toString() ?? json['numCuenta']?.toString() ?? '',
      idServicio: json['idServicio']?.toString() ?? '',
      idProducto: json['idProducto']?.toString() ?? '',
      nombreServicio: json['nombreServicio']?.toString() ?? '',
      nombreProducto: json['nombreProducto']?.toString() ?? '',
      referencia: json['referencia']?.toString() ?? '',
      monto: (json['monto'] is num) ? (json['monto'] as num).toDouble() : double.tryParse(json['monto']?.toString() ?? '0.0') ?? 0.0,
      upc: json['upc']?.toString() ?? '',
      estado: json['estado']?.toString() ?? 'PENDIENTE',
      folioAutorizacion: json['folioAutorizacion']?.toString(),
      folioTransaccionGp: json['folioTransaccionGp']?.toString(),
      saldoRestante: json['saldoRestante'] != null
          ? ((json['saldoRestante'] is num) ? (json['saldoRestante'] as num).toDouble() : double.tryParse(json['saldoRestante'].toString()))
          : null,
      mensaje: json['mensaje']?.toString(),
      creadoEn: json['fecha']?.toString() ?? json['creadoEn']?.toString(),
      legend: (legendLimpia == null || legendLimpia.isEmpty) ? null : legendLimpia,
    );
  }
}
