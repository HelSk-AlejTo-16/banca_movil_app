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
      idBancaria: json['id']?.toString() ??
          json['idBancaria']?.toString() ??
          json['idCuenta']?.toString() ??
          '',
      numeroCuenta: json['numeroCuenta']?.toString() ?? '',
      clabe: json['clabe']?.toString() ?? '',
      saldo: (json['saldo'] is num)
          ? (json['saldo'] as num).toDouble()
          : double.tryParse(json['saldo']?.toString() ?? '0.0') ?? 0.0,
      activa: json['activa'] == true,
    );
  }
}

class DireccionModel {
  final String calle;
  final String numeroExterior;
  final String? numeroInterior;
  final String colonia;
  final String municipio;
  final String estado;
  final String codigoPostal;
  final String pais;

  DireccionModel({
    required this.calle,
    required this.numeroExterior,
    this.numeroInterior,
    required this.colonia,
    required this.municipio,
    required this.estado,
    required this.codigoPostal,
    required this.pais,
  });

  factory DireccionModel.fromJson(Map<String, dynamic> json) {
    return DireccionModel(
      calle: json['calle']?.toString() ?? '',
      numeroExterior: json['numeroExterior']?.toString() ?? '',
      numeroInterior: json['numeroInterior']?.toString(),
      colonia: json['colonia']?.toString() ?? '',
      municipio: json['municipio']?.toString() ?? '',
      estado: json['estado']?.toString() ?? '',
      codigoPostal: json['codigoPostal']?.toString() ?? '',
      pais: json['pais']?.toString() ?? 'México',
    );
  }

  Map<String, dynamic> toJson() => {
        'calle': calle,
        'numeroExterior': numeroExterior,
        if (numeroInterior != null && numeroInterior!.trim().isNotEmpty)
          'numeroInterior': numeroInterior,
        'colonia': colonia,
        'municipio': municipio,
        'estado': estado,
        'codigoPostal': codigoPostal,
        'pais': pais,
      };
}

class InformacionLaboralModel {
  final double ingresoMensual;
  final String ocupacion;
  final String? empresa;

  InformacionLaboralModel({
    required this.ingresoMensual,
    required this.ocupacion,
    this.empresa,
  });

  factory InformacionLaboralModel.fromJson(Map<String, dynamic> json) {
    return InformacionLaboralModel(
      ingresoMensual: (json['ingresoMensual'] is num)
          ? (json['ingresoMensual'] as num).toDouble()
          : double.tryParse(json['ingresoMensual']?.toString() ?? '0.0') ?? 0.0,
      ocupacion: json['ocupacion']?.toString() ?? '',
      empresa: json['empresa']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'ingresoMensual': ingresoMensual,
        'ocupacion': ocupacion,
        if (empresa != null && empresa!.trim().isNotEmpty)
          'empresa': empresa!.trim(),
      };
}

class ClientePerfil {
  final String id;
  final String? creadoEn;
  final bool activo;
  final String nombre;
  final String? segundoNombre;
  final String apellidoPaterno;
  final String? apellidoMaterno;
  final String fechaNacimiento;
  final String sexo;
  final String estadoCivil;
  final String curp;
  final String rfc;
  final String nacionalidad;
  final String correo;
  final String telefonoMovil;
  final String? telefonoAlternativo;
  final DireccionModel? direccion;
  final InformacionLaboralModel? informacionLaboral;
  final List<CuentaBancaria> cuentas;

  ClientePerfil({
    required this.id,
    this.creadoEn,
    required this.activo,
    required this.nombre,
    this.segundoNombre,
    required this.apellidoPaterno,
    this.apellidoMaterno,
    required this.fechaNacimiento,
    required this.sexo,
    required this.estadoCivil,
    required this.curp,
    required this.rfc,
    required this.nacionalidad,
    required this.correo,
    required this.telefonoMovil,
    this.telefonoAlternativo,
    this.direccion,
    this.informacionLaboral,
    required this.cuentas,
  });

  String get nombreCompleto {
    final partes = [
      nombre,
      if (segundoNombre != null && segundoNombre!.trim().isNotEmpty) segundoNombre!,
      apellidoPaterno,
      if (apellidoMaterno != null && apellidoMaterno!.trim().isNotEmpty) apellidoMaterno!,
    ];
    return partes.join(' ');
  }

  factory ClientePerfil.fromJson(Map<String, dynamic> json) {
    final cuentasRaw = json['cuentas'] is List ? (json['cuentas'] as List) : <dynamic>[];
    return ClientePerfil(
      id: json['id']?.toString() ?? '',
      creadoEn: json['creadoEn']?.toString(),
      activo: json['activo'] != false,
      nombre: json['nombre']?.toString() ?? '',
      segundoNombre: json['segundoNombre']?.toString(),
      apellidoPaterno: json['apellidoPaterno']?.toString() ?? '',
      apellidoMaterno: json['apellidoMaterno']?.toString(),
      fechaNacimiento: json['fechaNacimiento']?.toString() ?? '',
      sexo: json['sexo']?.toString() ?? 'M',
      estadoCivil: json['estadoCivil']?.toString() ?? 'Soltero',
      curp: json['curp']?.toString() ?? '',
      rfc: json['rfc']?.toString() ?? '',
      nacionalidad: json['nacionalidad']?.toString() ?? 'Mexicana',
      correo: json['correo']?.toString() ?? '',
      telefonoMovil: json['telefonoMovil']?.toString() ?? '',
      telefonoAlternativo: json['telefonoAlternativo']?.toString(),
      direccion: json['direccion'] is Map<String, dynamic>
          ? DireccionModel.fromJson(json['direccion'] as Map<String, dynamic>)
          : (json['direccion'] is Map
              ? DireccionModel.fromJson(Map<String, dynamic>.from(json['direccion'] as Map))
              : null),
      informacionLaboral: json['informacionLaboral'] is Map<String, dynamic>
          ? InformacionLaboralModel.fromJson(json['informacionLaboral'] as Map<String, dynamic>)
          : (json['informacionLaboral'] is Map
              ? InformacionLaboralModel.fromJson(Map<String, dynamic>.from(json['informacionLaboral'] as Map))
              : null),
      cuentas: cuentasRaw
          .whereType<Map>()
          .map((c) => CuentaBancaria.fromJson(Map<String, dynamic>.from(c)))
          .toList(),
    );
  }
}
