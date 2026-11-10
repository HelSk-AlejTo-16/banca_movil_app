class LoginRequest {
  final String correo;
  final String password;
  final String plataforma;

  LoginRequest({
    required this.correo,
    required this.password,
    this.plataforma = "MOVIL",
  });

  Map<String, dynamic> toJson() => {
        'correo': correo,
        'password': password,
        'plataforma': plataforma,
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
    );
  }
}

class Verificar2faRequest {
  final String ticketTemporal;
  final String codigoOtp;
  final bool forzarCierreSesion;

  Verificar2faRequest({
    required this.ticketTemporal,
    required this.codigoOtp,
    this.forzarCierreSesion = false,
  });

  Map<String, dynamic> toJson() => {
        'ticketTemporal': ticketTemporal,
        'codigoOtp': codigoOtp,
        'forzarCierreSesion': forzarCierreSesion,
      };
}

class Reenviar2faRequest {
  final String ticketTemporal;

  Reenviar2faRequest({required this.ticketTemporal});

  Map<String, dynamic> toJson() => {
        'ticketTemporal': ticketTemporal,
      };
}
