class LoginRequest {
  final String correo;
  final String password;
  final String plataforma;
  final String? metodo2fa;

  LoginRequest({
    required this.correo,
    required this.password,
    this.plataforma = "MOVIL",
    this.metodo2fa,
  });

  Map<String, dynamic> toJson() => {
        'correo': correo,
        'password': password,
        'plataforma': plataforma,
        if (metodo2fa != null && metodo2fa!.trim().isNotEmpty)
          'metodo2fa': metodo2fa!.trim(),
      };
}

class LoginResponse {
  final String? token;
  final String? tipo;
  final int expiraEnSegundos;
  final String modoAcceso;
  final bool requiere2fa;
  final bool sesionActivaPrevia;
  final String? plataformaPrevia;
  final String? mensajeSesion;
  final String? codigoOtpSimulado;
  final String metodo2fa;
  final bool requiereConfigurarTotp;
  final String? totpOtpAuthUri;
  final String? totpSecretoManual;

  LoginResponse({
    this.token,
    this.tipo,
    required this.expiraEnSegundos,
    required this.modoAcceso,
    required this.requiere2fa,
    required this.sesionActivaPrevia,
    this.plataformaPrevia,
    this.mensajeSesion,
    this.codigoOtpSimulado,
    this.metodo2fa = 'TOTP',
    this.requiereConfigurarTotp = false,
    this.totpOtpAuthUri,
    this.totpSecretoManual,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      token: json['token']?.toString(),
      tipo: json['tipo']?.toString(),
      expiraEnSegundos: json['expiraEnSegundos'] is int
          ? json['expiraEnSegundos']
          : int.tryParse(json['expiraEnSegundos']?.toString() ?? '3600') ?? 3600,
      modoAcceso: json['modoAcceso']?.toString() ?? 'FULL',
      requiere2fa: json['requiere2fa'] == true,
      sesionActivaPrevia: json['sesionActivaPrevia'] == true,
      plataformaPrevia: json['plataformaPrevia']?.toString(),
      mensajeSesion: json['mensajeSesion']?.toString(),
      codigoOtpSimulado: json['codigoOtpSimulado']?.toString(),
      metodo2fa: json['metodo2fa']?.toString() ?? 'TOTP',
      requiereConfigurarTotp: json['requiereConfigurarTotp'] == true,
      totpOtpAuthUri: json['totpOtpAuthUri']?.toString(),
      totpSecretoManual: json['totpSecretoManual']?.toString(),
    );
  }
}

class TotpSetupData {
  final String secretoManual;
  final String otpauthUri;
  final String emisor;
  final String correo;
  final bool totpHabilitado;

  const TotpSetupData({
    required this.secretoManual,
    required this.otpauthUri,
    required this.emisor,
    required this.correo,
    required this.totpHabilitado,
  });

  factory TotpSetupData.fromJson(Map<String, dynamic> json) {
    return TotpSetupData(
      secretoManual: json['secretoManual']?.toString() ?? '',
      otpauthUri: json['otpauthUri']?.toString() ?? '',
      emisor: json['emisor']?.toString() ?? 'Banca Digital',
      correo: json['correo']?.toString() ?? '',
      totpHabilitado: json['totpHabilitado'] == true,
    );
  }
}

class Verificar2faRequest {
  final String ticketTemporal;
  final String codigoOtp;
  final bool forzarCierreSesion;
  final String metodo2fa;

  Verificar2faRequest({
    required this.ticketTemporal,
    required this.codigoOtp,
    this.forzarCierreSesion = false,
    this.metodo2fa = "TOTP",
  });

  Map<String, dynamic> toJson() => {
        'ticketTemporal': ticketTemporal,
        'codigoOtp': codigoOtp,
        'forzarCierreSesion': forzarCierreSesion,
        'metodo2fa': metodo2fa,
      };
}

class Reenviar2faRequest {
  final String ticketTemporal;
  final String metodo2fa;

  Reenviar2faRequest({
    required this.ticketTemporal,
    this.metodo2fa = "TOTP",
  });

  Map<String, dynamic> toJson() => {
        'ticketTemporal': ticketTemporal,
        'metodo2fa': metodo2fa,
      };
}
