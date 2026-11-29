class AdminResumen {
  final int totalClientes;
  final int clientesActivos;
  final int clientesInactivos;
  final int usuariosBloqueados;
  final int totalCuentas;
  final double saldoTotalSistema;
  final int totalPagos;
  final int pagosFallidos;

  const AdminResumen({
    required this.totalClientes,
    required this.clientesActivos,
    required this.clientesInactivos,
    required this.usuariosBloqueados,
    required this.totalCuentas,
    required this.saldoTotalSistema,
    required this.totalPagos,
    required this.pagosFallidos,
  });

  factory AdminResumen.fromJson(Map<String, dynamic> json) {
    return AdminResumen(
      totalClientes: _asInt(json['totalClientes']),
      clientesActivos: _asInt(json['clientesActivos']),
      clientesInactivos: _asInt(json['clientesInactivos']),
      usuariosBloqueados: _asInt(json['usuariosBloqueados']),
      totalCuentas: _asInt(json['totalCuentas']),
      saldoTotalSistema: _asDouble(json['saldoTotalSistema']),
      totalPagos: _asInt(json['totalPagos']),
      pagosFallidos: _asInt(json['pagosFallidos']),
    );
  }
}

class AdminCuentaResumen {
  final String id;
  final String clienteId;
  final String numeroCuenta;
  final String clabe;
  final double saldo;
  final bool activa;
  final String? creadoEn;

  const AdminCuentaResumen({
    required this.id,
    required this.clienteId,
    required this.numeroCuenta,
    required this.clabe,
    required this.saldo,
    required this.activa,
    this.creadoEn,
  });

  factory AdminCuentaResumen.fromJson(Map<String, dynamic> json) {
    return AdminCuentaResumen(
      id: json['id']?.toString() ?? '',
      clienteId: json['clienteId']?.toString() ?? '',
      numeroCuenta: json['numeroCuenta']?.toString() ?? '',
      clabe: json['clabe']?.toString() ?? '',
      saldo: _asDouble(json['saldo']),
      activa: json['activa'] == true,
      creadoEn: json['creadoEn']?.toString(),
    );
  }
}

class AdminUsuarioItem {
  final String idCliente;
  final String? idUsuario;
  final String nombreCompleto;
  final String correo;
  final String rol;
  final bool activo;
  final bool bloqueado;
  final int intentosFallidos;
  final String? fechaBloqueo;
  final String? plataformaActiva;
  final String curp;
  final String rfc;
  final String? telefonoMovil;
  final String? creadoEn;
  final List<AdminCuentaResumen> cuentas;
  final bool totpHabilitado;

  const AdminUsuarioItem({
    required this.idCliente,
    this.idUsuario,
    required this.nombreCompleto,
    required this.correo,
    required this.rol,
    required this.activo,
    required this.bloqueado,
    required this.intentosFallidos,
    this.fechaBloqueo,
    this.plataformaActiva,
    required this.curp,
    required this.rfc,
    this.telefonoMovil,
    this.creadoEn,
    required this.cuentas,
    this.totpHabilitado = false,
  });

  bool get esAdmin => rol == 'ROLE_ADMIN';

  double get saldoTotal =>
      cuentas.fold<double>(0.0, (sum, c) => sum + c.saldo);

  factory AdminUsuarioItem.fromJson(Map<String, dynamic> json) {
    final rawCuentas = json['cuentas'];
    final cuentas = rawCuentas is List
        ? rawCuentas
            .whereType<Map>()
            .map((e) => AdminCuentaResumen.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <AdminCuentaResumen>[];

    return AdminUsuarioItem(
      idCliente: json['idCliente']?.toString() ?? '',
      idUsuario: json['idUsuario']?.toString(),
      nombreCompleto: json['nombreCompleto']?.toString() ?? 'Sin nombre',
      correo: json['correo']?.toString() ?? '',
      rol: json['rol']?.toString() ?? 'ROLE_USER',
      activo: json['activo'] == true,
      bloqueado: json['bloqueado'] == true,
      intentosFallidos: _asInt(json['intentosFallidos']),
      fechaBloqueo: json['fechaBloqueo']?.toString(),
      plataformaActiva: json['plataformaActiva']?.toString(),
      curp: json['curp']?.toString() ?? '',
      rfc: json['rfc']?.toString() ?? '',
      telefonoMovil: json['telefonoMovil']?.toString(),
      creadoEn: json['creadoEn']?.toString(),
      cuentas: cuentas,
      totpHabilitado: json['totpHabilitado'] == true,
    );
  }
}

class AdminPaginaUsuarios {
  final List<AdminUsuarioItem> contenido;
  final int pagina;
  final int tamano;
  final int totalElementos;
  final int totalPaginas;
  final bool primera;
  final bool ultima;

  const AdminPaginaUsuarios({
    required this.contenido,
    required this.pagina,
    required this.tamano,
    required this.totalElementos,
    required this.totalPaginas,
    required this.primera,
    required this.ultima,
  });

  factory AdminPaginaUsuarios.fromJson(Map<String, dynamic> json) {
    final rawContenido = json['contenido'];
    final lista = rawContenido is List
        ? rawContenido
            .whereType<Map>()
            .map((e) => AdminUsuarioItem.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <AdminUsuarioItem>[];

    return AdminPaginaUsuarios(
      contenido: lista,
      pagina: _asInt(json['pagina']),
      tamano: _asInt(json['tamano'], fallback: 15),
      totalElementos: _asInt(json['totalElementos']),
      totalPaginas: _asInt(json['totalPaginas']),
      primera: json['primera'] == true,
      ultima: json['ultima'] == true,
    );
  }
}

int _asInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

double _asDouble(dynamic value, {double fallback = 0.0}) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}
