class GenericResponse<T> {
  final int codigo;
  final String mensaje;
  final T? datos;
  final Map<String, dynamic>? errores;
  final bool esErrorDeRed;

  GenericResponse({
    required this.codigo,
    required this.mensaje,
    this.datos,
    this.errores,
    this.esErrorDeRed = false,
  });

  bool get isSuccess => codigo == 0;

  factory GenericResponse.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic json)? fromJsonT,
  ) {
    return GenericResponse<T>(
      codigo: json['codigo'] is int ? json['codigo'] : int.tryParse(json['codigo']?.toString() ?? '1') ?? 1,
      mensaje: json['mensaje']?.toString() ?? '',
      datos: (json['datos'] != null && fromJsonT != null) ? fromJsonT(json['datos']) : json['datos'] as T?,
      errores: json['errores'] != null ? Map<String, dynamic>.from(json['errores']) : null,
      esErrorDeRed: false,
    );
  }
}
