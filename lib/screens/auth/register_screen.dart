import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/mexico_locations.dart';
import '../../core/constants/salary_ranges.dart';
import '../../core/utils/curp_rfc_validator.dart';
import '../../core/utils/input_security_validator.dart';
import '../../core/widgets/glass_widgets.dart';
import '../../core/widgets/occupation_selector.dart';
import '../../core/widgets/searchable_catalog_field.dart';
import '../../providers/auth_provider.dart';
import 'confirm_account_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  int _currentStep = 0;

  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();
  final _step3Key = GlobalKey<FormState>();
  final _step4Key = GlobalKey<FormState>();

  // Paso 1: Datos Personales e Identificación
  final _nombreCtrl = TextEditingController();
  final _segundoNombreCtrl = TextEditingController();
  final _apellidoPaternoCtrl = TextEditingController();
  final _apellidoMaternoCtrl = TextEditingController();
  final _curpCtrl = TextEditingController();
  final _rfcCtrl = TextEditingController();
  DateTime? _fechaNacimiento;
  String _sexo = "M";
  String _estadoCivil = "Soltero";
  static const String _nacionalidad = "Mexicana";
  String _claveEstadoNacimiento = "DF";

  // Paso 2: Contacto y Seguridad
  final _correoCtrl = TextEditingController();
  final _telefonoMovilCtrl = TextEditingController();
  final _telefonoAltCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmarPasswordCtrl = TextEditingController();
  bool _obscurePass = true;
  bool _obscureConfirm = true;

  // Paso 3: Domicilio (País, Estado, Ciudad/Municipio y Colonia vía APIs)
  final _calleCtrl = TextEditingController();
  final _numExtCtrl = TextEditingController();
  final _numIntCtrl = TextEditingController();
  final _cpCtrl = TextEditingController();
  String _paisSeleccionado = "México";
  String _paisIso2 = "MX";
  String _estadoDomicilio = "Ciudad de México";
  String? _municipioSeleccionado;
  String? _coloniaSeleccionada;
  List<PaisApiOption> _paisesApi = [];
  List<String> _estadosApi = [];
  List<String> _municipiosApi = [];
  List<String> _coloniasApi = [];
  bool _buscandoCp = false;
  bool _cargandoPaises = false;
  bool _cargandoEstados = false;
  bool _cargandoMunicipios = false;
  bool _cargandoColonias = false;
  bool _coloniasFiltradasPorCp = false;
  Timer? _cpDebounce;

  // Paso 4: Ocupación, empresa e ingresos
  final _ocupacionCtrl = TextEditingController();
  final _empresaCtrl = TextEditingController();
  double? _ingresoMensualSeleccionado;

  // Focos y validación secuencial (un campo a la vez)
  final _nombreFocus = FocusNode();
  final _segundoNombreFocus = FocusNode();
  final _apellidoPaternoFocus = FocusNode();
  final _apellidoMaternoFocus = FocusNode();
  final _curpFocus = FocusNode();
  final _rfcFocus = FocusNode();
  final _correoFocus = FocusNode();
  final _telefonoMovilFocus = FocusNode();
  final _telefonoAltFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmarPasswordFocus = FocusNode();
  final _cpFocus = FocusNode();
  final _calleFocus = FocusNode();
  final _numExtFocus = FocusNode();
  final _numIntFocus = FocusNode();
  final _empresaFocus = FocusNode();

  String? _campoErrorActivo;
  String? _mensajeErrorActivo;

  // Verificación de disponibilidad en tiempo real
  Timer? _correoDebounce;
  bool _verificandoCorreo = false;
  bool _verificandoPasoServidor = false;
  String _ultimoCorreoConsultado = '';
  bool? _correoDisponible;
  String? _errorCorreoServidor;
  String? _errorCurpServidor;
  String? _errorRfcServidor;

  // Paso 5: Revisión paso por paso (1 sección a la vez)
  int _reviewSubStep = 0;
  bool _regresarARevision = false;

  static const List<String> _estadosCiviles = [
    "Soltero",
    "Casado",
    "Divorciado",
    "Viudo",
    "Concubinato",
  ];

  @override
  void initState() {
    super.initState();
    _cargarUbicacionesIniciales();
  }

  @override
  void dispose() {
    _cpDebounce?.cancel();
    _correoDebounce?.cancel();
    for (final c in [
      _nombreCtrl,
      _segundoNombreCtrl,
      _apellidoPaternoCtrl,
      _apellidoMaternoCtrl,
      _curpCtrl,
      _rfcCtrl,
      _correoCtrl,
      _telefonoMovilCtrl,
      _telefonoAltCtrl,
      _passwordCtrl,
      _confirmarPasswordCtrl,
      _calleCtrl,
      _numExtCtrl,
      _numIntCtrl,
      _cpCtrl,
      _ocupacionCtrl,
      _empresaCtrl,
    ]) {
      c.dispose();
    }
    for (final f in [
      _nombreFocus,
      _segundoNombreFocus,
      _apellidoPaternoFocus,
      _apellidoMaternoFocus,
      _curpFocus,
      _rfcFocus,
      _correoFocus,
      _telefonoMovilFocus,
      _telefonoAltFocus,
      _passwordFocus,
      _confirmarPasswordFocus,
      _cpFocus,
      _calleFocus,
      _numExtFocus,
      _numIntFocus,
      _empresaFocus,
    ]) {
      f.dispose();
    }
    super.dispose();
  }

  void _actualizarSugerenciaCurpYRfc() {
    final nombre = _nombreCtrl.text.trim();
    final pat = _apellidoPaternoCtrl.text.trim();
    if (nombre.length < 2 || pat.length < 2 || _fechaNacimiento == null) {
      return;
    }

    final curpSugerida = CurpRfcValidator.generarCurpValida(
      nombre: nombre,
      apellidoPaterno: pat,
      apellidoMaterno: _apellidoMaternoCtrl.text.trim(),
      fechaNacimiento: _fechaNacimiento!,
      sexo: _sexo,
      claveEstado: _claveEstadoNacimiento,
    );

    final baseRfc10 = CurpRfcValidator.generarBaseRfc10(
      nombre: nombre,
      apellidoPaterno: pat,
      apellidoMaterno: _apellidoMaternoCtrl.text.trim(),
      fechaNacimiento: _fechaNacimiento!,
    );

    final rfcActual = _rfcCtrl.text.trim().toUpperCase();
    final nuevoRfc = rfcActual.length > 10
        ? '$baseRfc10${rfcActual.substring(10)}'
        : baseRfc10;

    setState(() {
      _curpCtrl.text = curpSugerida;
      _rfcCtrl.text = nuevoRfc;
      _errorCurpServidor = null;
      _errorRfcServidor = null;
      if (_campoErrorActivo == 'curp' || _campoErrorActivo == 'rfc') {
        _campoErrorActivo = null;
        _mensajeErrorActivo = null;
      }
    });
  }

  Future<void> _seleccionarFechaNacimiento() async {
    final ahora = DateTime.now();
    final fechaInicial =
        _fechaNacimiento ?? DateTime(ahora.year - 25, ahora.month, ahora.day);
    final seleccionada = await showDatePicker(
      context: context,
      initialDate: fechaInicial,
      firstDate: DateTime(1920),
      lastDate: ahora,
      helpText: "Selecciona tu fecha de nacimiento",
    );

    if (seleccionada != null) {
      setState(() {
        _fechaNacimiento = seleccionada;
        if (_campoErrorActivo == 'fechaNacimiento') {
          _campoErrorActivo = null;
          _mensajeErrorActivo = null;
        }
      });
      _actualizarSugerenciaCurpYRfc();
    }
  }

  String _formatearFechaIso(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return "$y-$m-$d";
  }

  String _formatearFechaVisible(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return "$d/$m/${dt.year}";
  }

  Future<void> _cargarUbicacionesIniciales() async {
    setState(() {
      _cargandoPaises = true;
      _cargandoEstados = true;
    });

    final paises = await MexicoLocations.consultarPaisesApi();
    if (!mounted) return;

    setState(() {
      _cargandoPaises = false;
      _paisesApi = paises;
    });

    await _cargarEstadosPorPais(_paisSeleccionado, iso2: _paisIso2);
  }

  Future<void> _cargarEstadosPorPais(String pais, {String? iso2}) async {
    final option = MexicoLocations.resolverPaisOption(pais, iso2: iso2);
    setState(() => _cargandoEstados = true);

    final estados = await MexicoLocations.consultarEstadosApi(
      pais: option.nombre,
      iso2: option.iso2,
    );
    if (!mounted || _paisSeleccionado != pais) return;

    String estadoInicial = '';
    if (estados.contains(_estadoDomicilio)) {
      estadoInicial = _estadoDomicilio;
    } else if (estados.isNotEmpty) {
      estadoInicial = estados.first;
    }

    setState(() {
      _cargandoEstados = false;
      _estadosApi = estados;
      _estadoDomicilio = estadoInicial;
    });

    if (estadoInicial.isNotEmpty) {
      await _cargarMunicipiosYColoniasPorEstado(estadoInicial);
    } else {
      setState(() {
        _cargandoMunicipios = false;
        _cargandoColonias = false;
        _municipiosApi = [];
        _coloniasApi = [];
        _municipioSeleccionado = null;
        _coloniaSeleccionada = null;
      });
    }
  }

  Future<void> _cargarColoniasPorMunicipio(
    String estado,
    String municipio, {
    String? coloniaPreferida,
  }) async {
    final paisActual = _paisSeleccionado;
    final isoActual = _paisIso2;

    setState(() {
      _cargandoColonias = true;
      _coloniasFiltradasPorCp = false;
    });

    final colonias = await MexicoLocations.consultarColoniasPorMunicipioApi(
      estado,
      municipio,
      pais: paisActual,
      iso2: isoActual,
    );
    if (!mounted ||
        _paisSeleccionado != paisActual ||
        _estadoDomicilio != estado ||
        _municipioSeleccionado != municipio) {
      return;
    }

    setState(() {
      _cargandoColonias = false;
      _coloniasApi = colonias;
      if (coloniaPreferida != null && colonias.contains(coloniaPreferida)) {
        _coloniaSeleccionada = coloniaPreferida;
      } else if (colonias.isNotEmpty) {
        _coloniaSeleccionada = colonias.first;
      } else if (coloniaPreferida != null && coloniaPreferida.isNotEmpty) {
        _coloniaSeleccionada = coloniaPreferida;
      } else if (!MexicoLocations.esPaisMexico(paisActual, iso2: isoActual)) {
        _coloniaSeleccionada ??= null;
      } else {
        _coloniaSeleccionada = null;
      }
    });
  }

  Future<void> _cargarMunicipiosYColoniasPorEstado(
    String estado, {
    String? municipioPreferido,
    String? coloniaPreferida,
    bool cargarColonias = true,
  }) async {
    final paisActual = _paisSeleccionado;
    final isoActual = _paisIso2;

    setState(() {
      _cargandoMunicipios = true;
      if (cargarColonias) {
        _cargandoColonias = true;
        _coloniasFiltradasPorCp = false;
      }
    });

    final municipios = await MexicoLocations.consultarMunicipiosPorEstadoApi(
      estado,
      pais: paisActual,
      iso2: isoActual,
    );
    if (!mounted ||
        _paisSeleccionado != paisActual ||
        _estadoDomicilio != estado) {
      return;
    }

    final munSeleccionado =
        (municipioPreferido != null && municipios.contains(municipioPreferido))
            ? municipioPreferido
            : (municipios.isNotEmpty ? municipios.first : null);

    setState(() {
      _cargandoMunicipios = false;
      _municipiosApi = municipios;
      _municipioSeleccionado = munSeleccionado;
    });

    if (cargarColonias && !_coloniasFiltradasPorCp) {
      if (munSeleccionado != null) {
        await _cargarColoniasPorMunicipio(
          estado,
          munSeleccionado,
          coloniaPreferida: coloniaPreferida,
        );
      } else if (mounted) {
        setState(() {
          _cargandoColonias = false;
          _coloniasApi = [];
          _coloniaSeleccionada = null;
        });
      }
    }
  }

  void _onCodigoPostalChanged(String valor) {
    _cpDebounce?.cancel();
    final cpLimpio = valor.trim();
    final esMx = MexicoLocations.esPaisMexico(_paisSeleccionado, iso2: _paisIso2);

    if ((esMx && cpLimpio.length != 5) || (!esMx && cpLimpio.length < 3)) {
      if (_coloniasFiltradasPorCp) {
        setState(() => _coloniasFiltradasPorCp = false);
        if (_municipioSeleccionado != null && _municipioSeleccionado!.isNotEmpty) {
          _cargarColoniasPorMunicipio(
            _estadoDomicilio,
            _municipioSeleccionado!,
          );
        }
      }
      return;
    }

    _cpDebounce = Timer(
      Duration(milliseconds: esMx ? 250 : 600),
      () => _buscarCodigoPostal(cpLimpio),
    );
  }

  Future<void> _buscarCodigoPostal(String cpLimpio) async {
    final paisActual = _paisSeleccionado;
    final isoActual = _paisIso2;
    setState(() => _buscandoCp = true);
    final res = await MexicoLocations.consultarCodigoPostal(
      cpLimpio,
      pais: paisActual,
      iso2: isoActual,
    );
    if (!mounted ||
        _cpCtrl.text.trim() != cpLimpio ||
        _paisSeleccionado != paisActual) {
      return;
    }

    if (res != null && res.colonias.isNotEmpty) {
      setState(() {
        _buscandoCp = false;
        if (res.estado.isNotEmpty) {
          _estadoDomicilio = res.estado;
          if (!_estadosApi.contains(res.estado)) {
            _estadosApi = [res.estado, ..._estadosApi];
          }
        }
        _municipiosApi = res.municipios;
        if (res.municipio != null && res.municipio!.isNotEmpty) {
          _municipioSeleccionado = res.municipio!;
        } else if (res.municipios.isNotEmpty) {
          _municipioSeleccionado = res.municipios.first;
        } else {
          _municipioSeleccionado = null;
        }
        _coloniasApi = res.colonias;
        _coloniaSeleccionada = res.colonias.first;
        _coloniasFiltradasPorCp = true;
      });
    } else {
      setState(() {
        _buscandoCp = false;
        _coloniasFiltradasPorCp = false;
      });
    }
  }

  bool _esMayorDeEdad(DateTime fecha) {
    final hoy = DateTime.now();
    int edad = hoy.year - fecha.year;
    if (hoy.month < fecha.month ||
        (hoy.month == fecha.month && hoy.day < fecha.day)) {
      edad--;
    }
    return edad >= 18;
  }

  void _limpiarErrorSiCoincide(String campo) {
    if (_campoErrorActivo == campo) {
      setState(() {
        _campoErrorActivo = null;
        _mensajeErrorActivo = null;
      });
    }
  }

  String? _errorDe(String campo) {
    if (campo == 'correo' && _errorCorreoServidor != null) {
      return _errorCorreoServidor;
    }
    if (campo == 'curp' && _errorCurpServidor != null) {
      return _errorCurpServidor;
    }
    if (campo == 'rfc' && _errorRfcServidor != null) {
      return _errorRfcServidor;
    }
    if (_campoErrorActivo == campo) {
      return _mensajeErrorActivo;
    }
    return null;
  }

  void _marcarErrorUnico(String campo, String mensaje, {FocusNode? focusNode}) {
    setState(() {
      _campoErrorActivo = campo;
      _mensajeErrorActivo = mensaje;
    });
    if (focusNode != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && focusNode.canRequestFocus) {
          focusNode.requestFocus();
        }
      });
    }
  }

  void _onCorreoChanged(String valor) {
    _correoDebounce?.cancel();
    final correoLimpio = valor.trim().toLowerCase();

    setState(() {
      if (_campoErrorActivo == 'correo') {
        _campoErrorActivo = null;
        _mensajeErrorActivo = null;
      }
      _errorCorreoServidor = null;
      _correoDisponible = null;
      _ultimoCorreoConsultado = '';
    });

    if (InputSecurityValidator.validarCorreoSeguro(correoLimpio) != null) {
      return;
    }

    _correoDebounce = Timer(
      const Duration(milliseconds: 450),
      () => _verificarCorreoEnServidor(correoLimpio),
    );
  }

  Future<bool?> _verificarCorreoEnServidor(String correoLimpio) async {
    if (!mounted) return null;
    setState(() => _verificandoCorreo = true);

    final datos = await context
        .read<AuthProvider>()
        .verificarDisponibilidadRegistro(correo: correoLimpio);

    if (!mounted || _correoCtrl.text.trim().toLowerCase() != correoLimpio) {
      return null;
    }

    final disponible = datos?['correoDisponible'] as bool?;
    setState(() {
      _verificandoCorreo = false;
      _ultimoCorreoConsultado = correoLimpio;
      _correoDisponible = disponible;
      _errorCorreoServidor = disponible == false
          ? "Este correo electrónico ya está registrado. Usa otro o inicia sesión."
          : null;
    });
    return disponible;
  }

  Future<bool> _validarPasoActualAsync(int step) async {
    setState(() {
      _campoErrorActivo = null;
      _mensajeErrorActivo = null;
    });

    switch (step) {
      case 0:
        final errNombre = _validarSoloLetras(_nombreCtrl.text, "nombre");
        if (errNombre != null) {
          _marcarErrorUnico('nombre', errNombre, focusNode: _nombreFocus);
          return false;
        }
        if (_segundoNombreCtrl.text.trim().isNotEmpty) {
          final errSeg = _validarSoloLetras(
            _segundoNombreCtrl.text,
            "segundo nombre",
            obligatorio: false,
          );
          if (errSeg != null) {
            _marcarErrorUnico('segundoNombre', errSeg, focusNode: _segundoNombreFocus);
            return false;
          }
        }
        final errPat = _validarSoloLetras(_apellidoPaternoCtrl.text, "apellido paterno");
        if (errPat != null) {
          _marcarErrorUnico('apellidoPaterno', errPat, focusNode: _apellidoPaternoFocus);
          return false;
        }
        if (_apellidoMaternoCtrl.text.trim().isNotEmpty) {
          final errMat = _validarSoloLetras(
            _apellidoMaternoCtrl.text,
            "apellido materno",
            obligatorio: false,
          );
          if (errMat != null) {
            _marcarErrorUnico('apellidoMaterno', errMat, focusNode: _apellidoMaternoFocus);
            return false;
          }
        }
        if (_fechaNacimiento == null) {
          _marcarErrorUnico('fechaNacimiento', "Selecciona tu fecha de nacimiento.");
          return false;
        }
        if (!_esMayorDeEdad(_fechaNacimiento!)) {
          _marcarErrorUnico(
            'fechaNacimiento',
            "Debes ser mayor de 18 años para abrir una cuenta.",
          );
          return false;
        }
        final errCurp = CurpRfcValidator.validarCurp(
          _curpCtrl.text,
          _fechaNacimiento,
          _sexo,
        );
        if (errCurp != null) {
          _marcarErrorUnico('curp', errCurp, focusNode: _curpFocus);
          return false;
        }
        final errRfc = CurpRfcValidator.validarRfc(_rfcCtrl.text, _fechaNacimiento);
        if (errRfc != null) {
          _marcarErrorUnico('rfc', errRfc, focusNode: _rfcFocus);
          return false;
        }

        // Validación en BD de CURP y RFC antes de avanzar
        setState(() => _verificandoPasoServidor = true);
        final dispPaso1 = await context
            .read<AuthProvider>()
            .verificarDisponibilidadRegistro(
              curp: _curpCtrl.text.trim().toUpperCase(),
              rfc: _rfcCtrl.text.trim().toUpperCase(),
            );
        if (!mounted) return false;
        setState(() => _verificandoPasoServidor = false);

        if (dispPaso1 != null) {
          if (dispPaso1['curpDisponible'] == false) {
            setState(() {
              _errorCurpServidor = "Esta CURP ya se encuentra registrada en otra cuenta.";
            });
            _marcarErrorUnico(
              'curp',
              "Esta CURP ya se encuentra registrada en otra cuenta.",
              focusNode: _curpFocus,
            );
            return false;
          }
          if (dispPaso1['rfcDisponible'] == false) {
            setState(() {
              _errorRfcServidor = "Este RFC ya se encuentra registrado en otra cuenta.";
            });
            _marcarErrorUnico(
              'rfc',
              "Este RFC ya se encuentra registrado en otra cuenta.",
              focusNode: _rfcFocus,
            );
            return false;
          }
        }
        return true;

      case 1:
        final correoLimpio = _correoCtrl.text.trim().toLowerCase();
        final errCorreo = InputSecurityValidator.validarCorreoSeguro(correoLimpio);
        if (errCorreo != null) {
          _marcarErrorUnico('correo', errCorreo, focusNode: _correoFocus);
          return false;
        }
        if (_ultimoCorreoConsultado != correoLimpio || _correoDisponible == null) {
          setState(() => _verificandoPasoServidor = true);
          await _verificarCorreoEnServidor(correoLimpio);
          if (!mounted) return false;
          setState(() => _verificandoPasoServidor = false);
        }
        if (_correoDisponible == false) {
          _marcarErrorUnico(
            'correo',
            "Este correo electrónico ya está registrado. Usa otro o inicia sesión.",
            focusNode: _correoFocus,
          );
          return false;
        }

        final telMovil = _telefonoMovilCtrl.text.trim();
        if (!RegExp(r'^\d{10}$').hasMatch(telMovil)) {
          _marcarErrorUnico(
            'telefonoMovil',
            "Debe contener exactamente 10 dígitos.",
            focusNode: _telefonoMovilFocus,
          );
          return false;
        }

        final telAlt = _telefonoAltCtrl.text.trim();
        if (telAlt.isNotEmpty && !RegExp(r'^\d{10}$').hasMatch(telAlt)) {
          _marcarErrorUnico(
            'telefonoAlt',
            "Si se ingresa, debe tener 10 dígitos.",
            focusNode: _telefonoAltFocus,
          );
          return false;
        }

        final pass = _passwordCtrl.text;
        if (pass.isEmpty) {
          _marcarErrorUnico(
            'password',
            "La contraseña es obligatoria.",
            focusNode: _passwordFocus,
          );
          return false;
        }
        final falt = CurpRfcValidator.obtenerRequisitosPasswordFaltantes(pass);
        if (falt.isNotEmpty) {
          _marcarErrorUnico(
            'password',
            "Falta: ${falt.join(', ')}",
            focusNode: _passwordFocus,
          );
          return false;
        }

        if (_confirmarPasswordCtrl.text != pass) {
          _marcarErrorUnico(
            'confirmarPassword',
            "Las contraseñas no coinciden.",
            focusNode: _confirmarPasswordFocus,
          );
          return false;
        }
        return true;

      case 2:
        if (_paisSeleccionado.trim().isEmpty) {
          _marcarErrorUnico('pais', "Selecciona un país.");
          return false;
        }
        final esMx = MexicoLocations.esPaisMexico(_paisSeleccionado, iso2: _paisIso2);
        final errCp = InputSecurityValidator.validarCodigoPostal(_cpCtrl.text, esMexico: esMx);
        if (errCp != null) {
          _marcarErrorUnico('cp', errCp, focusNode: _cpFocus);
          return false;
        }
        final errEstado = InputSecurityValidator.validarTextoSeguro(
          _estadoDomicilio,
          "El estado",
          max: 100,
        );
        if (errEstado != null) {
          _marcarErrorUnico('estado', errEstado);
          return false;
        }
        final errMun = InputSecurityValidator.validarTextoSeguro(
          _municipioSeleccionado,
          esMx ? "El municipio" : "La ciudad",
          max: 100,
        );
        if (errMun != null) {
          _marcarErrorUnico('municipio', errMun);
          return false;
        }
        final errCol = InputSecurityValidator.validarTextoSeguro(
          _coloniaSeleccionada,
          "La colonia",
          max: 100,
        );
        if (errCol != null) {
          _marcarErrorUnico('colonia', errCol);
          return false;
        }
        final errCalle = InputSecurityValidator.validarTextoSeguro(
          _calleCtrl.text,
          "La calle",
          max: 100,
        );
        if (errCalle != null) {
          _marcarErrorUnico('calle', errCalle, focusNode: _calleFocus);
          return false;
        }
        final errExt = InputSecurityValidator.validarNumeroDomicilio(
          _numExtCtrl.text,
          "El No. Exterior",
        );
        if (errExt != null) {
          _marcarErrorUnico('numExt', errExt, focusNode: _numExtFocus);
          return false;
        }
        if (_numIntCtrl.text.trim().isNotEmpty) {
          final errInt = InputSecurityValidator.validarNumeroDomicilio(
            _numIntCtrl.text,
            "El No. Interior",
            obligatorio: false,
          );
          if (errInt != null) {
            _marcarErrorUnico('numInt', errInt, focusNode: _numIntFocus);
            return false;
          }
        }
        return true;

      case 3:
        if (_ocupacionCtrl.text.trim().isEmpty) {
          _marcarErrorUnico('ocupacion', "Selecciona tu ocupación.");
          return false;
        }
        final errOcup = InputSecurityValidator.validarTextoSeguro(
          _ocupacionCtrl.text,
          "La ocupación",
          max: 100,
        );
        if (errOcup != null) {
          _marcarErrorUnico('ocupacion', errOcup);
          return false;
        }
        if (_empresaCtrl.text.trim().isNotEmpty) {
          final errEmp = InputSecurityValidator.validarTextoSeguro(
            _empresaCtrl.text,
            "La empresa",
            min: 2,
            max: 120,
            obligatorio: false,
          );
          if (errEmp != null) {
            _marcarErrorUnico('empresa', errEmp, focusNode: _empresaFocus);
            return false;
          }
        }
        if (_ingresoMensualSeleccionado == null) {
          _marcarErrorUnico('ingresoMensual', "Selecciona un rango salarial.");
          return false;
        }
        return true;

      default:
        return false;
    }
  }

  Future<void> _onStepContinue() async {
    if (_verificandoPasoServidor) return;

    if (_currentStep < 4) {
      final valido = await _validarPasoActualAsync(_currentStep);
      if (!mounted || !valido) return;

      if (_regresarARevision) {
        setState(() {
          _currentStep = 4;
          _regresarARevision = false;
        });
      } else if (_currentStep == 3) {
        setState(() {
          _currentStep = 4;
          _reviewSubStep = 0;
        });
      } else {
        setState(() => _currentStep++);
      }
      return;
    }

    if (_reviewSubStep < 3) {
      setState(() => _reviewSubStep++);
    } else {
      await _enviarRegistro();
    }
  }

  void _onStepCancel() {
    if (_currentStep == 4) {
      if (_reviewSubStep > 0) {
        setState(() => _reviewSubStep--);
      } else {
        setState(() => _currentStep = 3);
      }
      return;
    }
    if (_currentStep > 0) {
      setState(() {
        _campoErrorActivo = null;
        _mensajeErrorActivo = null;
        _regresarARevision = false;
        _currentStep--;
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _enviarRegistro() async {
    final ingreso = _ingresoMensualSeleccionado ?? 0.0;

    final payload = <String, dynamic>{
      'nombre': InputSecurityValidator.limpiar(_nombreCtrl.text),
      if (InputSecurityValidator.limpiar(_segundoNombreCtrl.text).isNotEmpty)
        'segundoNombre': InputSecurityValidator.limpiar(_segundoNombreCtrl.text),
      'apellidoPaterno': InputSecurityValidator.limpiar(_apellidoPaternoCtrl.text),
      if (InputSecurityValidator.limpiar(_apellidoMaternoCtrl.text).isNotEmpty)
        'apellidoMaterno': InputSecurityValidator.limpiar(_apellidoMaternoCtrl.text),
      'fechaNacimiento': _formatearFechaIso(_fechaNacimiento!),
      'sexo': _sexo,
      'estadoCivil': _estadoCivil,
      'curp': InputSecurityValidator.limpiar(_curpCtrl.text).toUpperCase(),
      'rfc': InputSecurityValidator.limpiar(_rfcCtrl.text).toUpperCase(),
      'nacionalidad': InputSecurityValidator.limpiar(_nacionalidad),
      'correo': InputSecurityValidator.limpiar(_correoCtrl.text).toLowerCase(),
      'password': _passwordCtrl.text,
      'telefonoMovil': _telefonoMovilCtrl.text.trim(),
      if (_telefonoAltCtrl.text.trim().isNotEmpty)
        'telefonoAlternativo': _telefonoAltCtrl.text.trim(),
      'direccion': {
        'calle': InputSecurityValidator.limpiar(_calleCtrl.text),
        'numeroExterior': InputSecurityValidator.limpiar(_numExtCtrl.text),
        if (InputSecurityValidator.limpiar(_numIntCtrl.text).isNotEmpty)
          'numeroInterior': InputSecurityValidator.limpiar(_numIntCtrl.text),
        'colonia': InputSecurityValidator.limpiar(_coloniaSeleccionada ?? ''),
        'municipio': InputSecurityValidator.limpiar(_municipioSeleccionado ?? ''),
        'estado': InputSecurityValidator.limpiar(_estadoDomicilio),
        'codigoPostal': _cpCtrl.text.trim(),
        'pais': InputSecurityValidator.limpiar(_paisSeleccionado),
      },
      'informacionLaboral': {
        'ingresoMensual': ingreso,
        'ocupacion': InputSecurityValidator.limpiar(_ocupacionCtrl.text),
        if (InputSecurityValidator.limpiar(_empresaCtrl.text).isNotEmpty)
          'empresa': InputSecurityValidator.limpiar(_empresaCtrl.text),
      },
    };

    final auth = context.read<AuthProvider>();
    final response = await auth.registrarCliente(payload);

    if (!mounted) return;

    if (response.isSuccess) {
      final datos = response.datos ?? <String, dynamic>{};
      final cuentas =
          datos['cuentas'] is List ? (datos['cuentas'] as List) : <dynamic>[];
      Map<String, dynamic>? cuenta;
      if (cuentas.isNotEmpty && cuentas.first is Map) {
        cuenta = Map<String, dynamic>.from(cuentas.first as Map);
      }

      final nombre = _nombreCtrl.text.trim();
      final correo = _correoCtrl.text.trim().toLowerCase();
      final password = _passwordCtrl.text;

      // Solicitar el envío de la clave de 6 dígitos por correo para confirmar la cuenta
      await auth.iniciarSesion(correo, password, metodo2fa: 'EMAIL');
      if (!mounted) return;

      final confirmada = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => ConfirmAccountScreen(
            nombre: nombre,
            correo: correo,
            password: password,
            numeroCuenta: cuenta?['numeroCuenta']?.toString(),
            clabe: cuenta?['clabe']?.toString(),
          ),
        ),
      );
      if (!mounted) return;

      if (confirmada == true) {
        await auth.cerrarSesion();
        if (!mounted) return;
        await _mostrarDialogoBienvenida(
          nombre: nombre,
          correo: correo,
          numeroCuenta: cuenta?['numeroCuenta']?.toString(),
          clabe: cuenta?['clabe']?.toString(),
        );
      } else {
        await auth.cerrarSesion();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.info,
            content: Text(
              "Tu registro para $correo quedó guardado. Inicia sesión para confirmar tu clave.",
            ),
          ),
        );
        Navigator.of(context).pop(correo);
      }
    } else {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Row(
            children: [
              Icon(Icons.error_outline, color: AppColors.danger),
              SizedBox(width: 10),
              Expanded(child: Text("No se pudo completar el registro")),
            ],
          ),
          content: SingleChildScrollView(
            child: Text(
              auth.errorMessage ?? response.mensaje,
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text("Revisar Datos"),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _mostrarDialogoBienvenida({
    required String nombre,
    required String correo,
    String? numeroCuenta,
    String? clabe,
  }) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Column(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Color(0x1F00D09C),
                child: Icon(Icons.check_circle_rounded, color: AppColors.success, size: 36),
              ),
              SizedBox(height: 12),
              Text(
                "¡Cuenta Confirmada y Activada!",
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "Bienvenido $nombre. Tu cuenta ha sido confirmada por correo electrónico y activada en GestoPago Core.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textSecondaryOf(ctx)),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariantOf(ctx),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderOf(ctx)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Correo: $correo", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    if (numeroCuenta != null && numeroCuenta.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _DatoCopiable(etiqueta: "Número de Cuenta", valor: numeroCuenta),
                    ],
                    if (clabe != null && clabe.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _DatoCopiable(etiqueta: "CLABE Interbancaria", valor: clabe),
                    ],
                  ],
                ),
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).pop(correo);
                },
                child: const Text("Ir a Iniciar Sesión"),
              ),
            ),
          ],
        );
      },
    );
  }

  String? _validarSoloLetras(String? val, String campo, {bool obligatorio = true}) {
    return InputSecurityValidator.validarSoloLetras(
      val,
      campo,
      obligatorio: obligatorio,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final faltantesPass =
        CurpRfcValidator.obtenerRequisitosPasswordFaltantes(_passwordCtrl.text);
    final esMexicoDomicilio =
        MexicoLocations.esPaisMexico(_paisSeleccionado, iso2: _paisIso2);
    final paisesDisponibles = (_paisesApi.isNotEmpty
            ? _paisesApi
            : MexicoLocations.paisesPorDefecto)
        .map((p) => p.nombre)
        .toList();
    final estadosDisponibles = [..._estadosApi];
    final estadoActualValido = estadosDisponibles.contains(_estadoDomicilio)
        ? _estadoDomicilio
        : (_estadoDomicilio.isNotEmpty ? _estadoDomicilio : null);
    final municipiosDisponibles = _municipiosApi;
    final municipioActualValido = (_municipioSeleccionado != null &&
            _municipioSeleccionado!.trim().isNotEmpty)
        ? _municipioSeleccionado
        : null;
    final coloniasDisponibles = _coloniasApi;
    final coloniaActualValida = (_coloniaSeleccionada != null &&
            _coloniaSeleccionada!.trim().isNotEmpty)
        ? _coloniaSeleccionada
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Crear Cuenta Bancaria"),
        actions: const [ThemeToggleButton()],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: GlassCard(
                borderRadius: 24,
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Stepper(
                  type: StepperType.vertical,
                  currentStep: _currentStep,
                  onStepContinue: (auth.isLoading || _verificandoPasoServidor) ? null : _onStepContinue,
                  onStepCancel: (auth.isLoading || _verificandoPasoServidor) ? null : _onStepCancel,
                  onStepTapped: (step) {
                    if (auth.isLoading || _verificandoPasoServidor) return;
                    if (step < _currentStep) {
                      setState(() {
                        _campoErrorActivo = null;
                        _mensajeErrorActivo = null;
                        _regresarARevision = false;
                        _currentStep = step;
                      });
                    }
                  },
                  controlsBuilder: (context, details) {
                    final enRevision = _currentStep == 4;
                    final esUltimoPasoFinal = enRevision && _reviewSubStep == 3;
                    final ocupado = auth.isLoading || _verificandoPasoServidor;

                    final String textoPrincipal;
                    if (enRevision) {
                      textoPrincipal = esUltimoPasoFinal
                          ? "Confirmar y Crear Cuenta"
                          : "Todo correcto, siguiente (${_reviewSubStep + 2}/4)";
                    } else if (_regresarARevision) {
                      textoPrincipal = "Guardar y Volver a Revisión";
                    } else if (_currentStep == 3) {
                      textoPrincipal = "Revisar Datos";
                    } else {
                      textoPrincipal = "Continuar";
                    }

                    final String textoSecundario;
                    if (_currentStep == 0) {
                      textoSecundario = "Cancelar";
                    } else if (enRevision && _reviewSubStep > 0) {
                      textoSecundario = "Anterior ($_reviewSubStep/4)";
                    } else {
                      textoSecundario = "Atrás";
                    }

                    return Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: ocupado ? null : details.onStepContinue,
                              child: ocupado
                                  ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        color: AppColors.isDark(context)
                                            ? const Color(0xFF04111F)
                                            : Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(textoPrincipal),
                            ),
                          ),
                          const SizedBox(width: 12),
                          OutlinedButton(
                            onPressed: ocupado ? null : details.onStepCancel,
                            child: Text(textoSecundario),
                          ),
                        ],
                      ),
                    );
                  },
                  steps: [
                // PASO 1
                Step(
                  title: const Text("Datos Personales e Identificación"),
                  subtitle: const Text("Nombre, fecha de nacimiento, CURP y RFC"),
                  isActive: _currentStep >= 0,
                  state: _currentStep > 0 ? StepState.complete : StepState.indexed,
                  content: Form(
                    key: _step1Key,
                    autovalidateMode: AutovalidateMode.disabled,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _nombreCtrl,
                          focusNode: _nombreFocus,
                          textCapitalization: TextCapitalization.words,
                          inputFormatters: InputSecurityValidator.soloLetrasFormatters(50),
                          onChanged: (_) {
                            _limpiarErrorSiCoincide('nombre');
                            _actualizarSugerenciaCurpYRfc();
                          },
                          decoration: InputDecoration(
                            labelText: "Nombre *",
                            prefixIcon: const Icon(Icons.person_outline),
                            errorText: _errorDe('nombre'),
                            errorMaxLines: 2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _segundoNombreCtrl,
                          focusNode: _segundoNombreFocus,
                          textCapitalization: TextCapitalization.words,
                          inputFormatters: InputSecurityValidator.soloLetrasFormatters(50),
                          onChanged: (_) {
                            _limpiarErrorSiCoincide('segundoNombre');
                            _actualizarSugerenciaCurpYRfc();
                          },
                          decoration: InputDecoration(
                            labelText: "Segundo Nombre (opcional)",
                            prefixIcon: const Icon(Icons.person_outline),
                            errorText: _errorDe('segundoNombre'),
                            errorMaxLines: 2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _apellidoPaternoCtrl,
                          focusNode: _apellidoPaternoFocus,
                          textCapitalization: TextCapitalization.words,
                          inputFormatters: InputSecurityValidator.soloLetrasFormatters(50),
                          onChanged: (_) {
                            _limpiarErrorSiCoincide('apellidoPaterno');
                            _actualizarSugerenciaCurpYRfc();
                          },
                          decoration: InputDecoration(
                            labelText: "Apellido Paterno *",
                            prefixIcon: const Icon(Icons.badge_outlined),
                            errorText: _errorDe('apellidoPaterno'),
                            errorMaxLines: 2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _apellidoMaternoCtrl,
                          focusNode: _apellidoMaternoFocus,
                          textCapitalization: TextCapitalization.words,
                          inputFormatters: InputSecurityValidator.soloLetrasFormatters(50),
                          onChanged: (_) {
                            _limpiarErrorSiCoincide('apellidoMaterno');
                            _actualizarSugerenciaCurpYRfc();
                          },
                          decoration: InputDecoration(
                            labelText: "Apellido Materno (opcional)",
                            prefixIcon: const Icon(Icons.badge_outlined),
                            errorText: _errorDe('apellidoMaterno'),
                            errorMaxLines: 2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: _seleccionarFechaNacimiento,
                          borderRadius: BorderRadius.circular(12),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: "Fecha de Nacimiento * (Mayor de 18 años)",
                              prefixIcon: const Icon(Icons.cake_outlined),
                              errorText: _errorDe('fechaNacimiento'),
                              errorMaxLines: 2,
                            ),
                            child: Text(
                              _fechaNacimiento != null
                                  ? _formatearFechaVisible(_fechaNacimiento!)
                                  : "Toca para seleccionar fecha",
                              style: TextStyle(
                                color: _fechaNacimiento != null
                                    ? AppColors.textPrimaryOf(context)
                                    : AppColors.textMutedOf(context),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _sexo,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: "Sexo *"),
                                items: const [
                                  DropdownMenuItem(value: "M", child: Text("Masculino")),
                                  DropdownMenuItem(value: "F", child: Text("Femenino")),
                                  DropdownMenuItem(value: "O", child: Text("Otro")),
                                ],
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _sexo = v);
                                    _actualizarSugerenciaCurpYRfc();
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _estadoCivil,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: "Estado Civil *"),
                                items: _estadosCiviles
                                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) setState(() => _estadoCivil = v);
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          initialValue: _nacionalidad,
                          readOnly: true,
                          decoration: const InputDecoration(
                            labelText: "Nacionalidad",
                            prefixIcon: Icon(Icons.flag_outlined),
                            suffixIcon: Icon(Icons.lock_outline, size: 18),
                            helperText: "Fijada en Mexicana por validación oficial de CURP.",
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _claveEstadoNacimiento,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: "Entidad de Nacimiento *",
                            prefixIcon: Icon(Icons.location_city_outlined),
                          ),
                          items: MexicoLocations.entidadesNacimientoCurp
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e.key,
                                  child: Text("${e.value} (${e.key})"),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _claveEstadoNacimiento = v);
                              _actualizarSugerenciaCurpYRfc();
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _curpCtrl,
                          focusNode: _curpFocus,
                          textCapitalization: TextCapitalization.characters,
                          maxLength: 18,
                          autocorrect: false,
                          enableSuggestions: false,
                          inputFormatters: InputSecurityValidator.alnumFiscalFormatters(18),
                          onChanged: (_) {
                            setState(() => _errorCurpServidor = null);
                            _limpiarErrorSiCoincide('curp');
                          },
                          decoration: InputDecoration(
                            labelText: "CURP * (18 caracteres)",
                            helperText:
                                "Sugerida según tus datos; verifícala o ajústala con tu constancia RENAPO.",
                            helperMaxLines: 2,
                            prefixIcon: const Icon(Icons.fingerprint_rounded),
                            counterText: "",
                            errorText: _errorDe('curp'),
                            errorMaxLines: 2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _rfcCtrl,
                          focusNode: _rfcFocus,
                          textCapitalization: TextCapitalization.characters,
                          maxLength: 13,
                          autocorrect: false,
                          enableSuggestions: false,
                          inputFormatters: InputSecurityValidator.alnumFiscalFormatters(13),
                          onChanged: (_) {
                            setState(() => _errorRfcServidor = null);
                            _limpiarErrorSiCoincide('rfc');
                          },
                          decoration: InputDecoration(
                            labelText: "RFC * (12 o 13 caracteres)",
                            hintText: "Ej. RAMC980515XXX",
                            helperText:
                                "Se precalculan los primeros 10 caracteres; completa los 3 dígitos de tu homoclave del SAT.",
                            helperMaxLines: 2,
                            prefixIcon: const Icon(Icons.assignment_ind_outlined),
                            counterText: "",
                            errorText: _errorDe('rfc'),
                            errorMaxLines: 2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // PASO 2
                Step(
                  title: const Text("Contacto y Credenciales de Acceso"),
                  subtitle: const Text("Correo, teléfonos y contraseña segura"),
                  isActive: _currentStep >= 1,
                  state: _currentStep > 1 ? StepState.complete : StepState.indexed,
                  content: Form(
                    key: _step2Key,
                    autovalidateMode: AutovalidateMode.disabled,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _correoCtrl,
                          focusNode: _correoFocus,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          enableSuggestions: false,
                          inputFormatters: InputSecurityValidator.emailFormatters,
                          onChanged: _onCorreoChanged,
                          decoration: InputDecoration(
                            labelText: "Correo Electrónico *",
                            prefixIcon: const Icon(Icons.email_outlined),
                            errorText: _errorDe('correo'),
                            errorMaxLines: 2,
                            helperText: _verificandoCorreo
                                ? "Verificando si el correo ya está registrado..."
                                : (_correoDisponible == true
                                    ? "Correo disponible para registro."
                                    : null),
                            suffixIcon: _verificandoCorreo
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    ),
                                  )
                                : (_correoDisponible == false
                                    ? const Icon(
                                        Icons.error_outline_rounded,
                                        color: AppColors.danger,
                                      )
                                    : (_correoDisponible == true
                                        ? const Icon(
                                            Icons.check_circle_rounded,
                                            color: AppColors.success,
                                          )
                                        : null)),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _telefonoMovilCtrl,
                          focusNode: _telefonoMovilFocus,
                          keyboardType: TextInputType.phone,
                          maxLength: 10,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          onChanged: (_) => _limpiarErrorSiCoincide('telefonoMovil'),
                          decoration: InputDecoration(
                            labelText: "Teléfono Móvil * (10 dígitos)",
                            prefixIcon: const Icon(Icons.phone_android_rounded),
                            counterText: "",
                            errorText: _errorDe('telefonoMovil'),
                            errorMaxLines: 2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _telefonoAltCtrl,
                          focusNode: _telefonoAltFocus,
                          keyboardType: TextInputType.phone,
                          maxLength: 10,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          onChanged: (_) => _limpiarErrorSiCoincide('telefonoAlt'),
                          decoration: InputDecoration(
                            labelText: "Teléfono Alternativo (opcional, 10 dígitos)",
                            prefixIcon: const Icon(Icons.phone_outlined),
                            counterText: "",
                            errorText: _errorDe('telefonoAlt'),
                            errorMaxLines: 2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _passwordCtrl,
                          focusNode: _passwordFocus,
                          obscureText: _obscurePass,
                          autocorrect: false,
                          enableSuggestions: false,
                          maxLength: 12,
                          inputFormatters: [
                            FilteringTextInputFormatter.deny(RegExp(r'[\x00-\x1F\x7F]')),
                          ],
                          onChanged: (_) {
                            _limpiarErrorSiCoincide('password');
                            setState(() {});
                          },
                          decoration: InputDecoration(
                            labelText: "Contraseña Bancaria * (8 a 12 caracteres)",
                            counterText: "",
                            prefixIcon: const Icon(Icons.lock_outline),
                            errorText: _errorDe('password'),
                            errorMaxLines: 2,
                            suffixIcon: IconButton(
                              icon: Icon(_obscurePass ? Icons.visibility_off : Icons.visibility),
                              onPressed: () => setState(() => _obscurePass = !_obscurePass),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        _IndicadoresPassword(
                          password: _passwordCtrl.text,
                          faltantes: faltantesPass,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _confirmarPasswordCtrl,
                          focusNode: _confirmarPasswordFocus,
                          obscureText: _obscureConfirm,
                          autocorrect: false,
                          enableSuggestions: false,
                          maxLength: 12,
                          inputFormatters: [
                            FilteringTextInputFormatter.deny(RegExp(r'[\x00-\x1F\x7F]')),
                          ],
                          onChanged: (_) => _limpiarErrorSiCoincide('confirmarPassword'),
                          decoration: InputDecoration(
                            labelText: "Confirmar Contraseña *",
                            counterText: "",
                            prefixIcon: const Icon(Icons.lock_reset_rounded),
                            errorText: _errorDe('confirmarPassword'),
                            errorMaxLines: 2,
                            suffixIcon: IconButton(
                              icon: Icon(_obscureConfirm ? Icons.visibility_off : Icons.visibility),
                              onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // PASO 3
                Step(
                  title: const Text("Domicilio del Titular"),
                  subtitle: const Text("País, código postal, estado y ciudad"),
                  isActive: _currentStep >= 2,
                  state: _currentStep > 2 ? StepState.complete : StepState.indexed,
                  content: Form(
                    key: _step3Key,
                    autovalidateMode: AutovalidateMode.disabled,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 6),
                        SearchableCatalogField(
                          key: ValueKey('reg_pais_${paisesDisponibles.length}_$_paisSeleccionado'),
                          value: _paisSeleccionado,
                          items: paisesDisponibles,
                          labelText: "País *",
                          sheetTitle: "Selecciona tu país",
                          searchHint: "Buscar país (ej. México, Colombia, Spain)...",
                          prefixIcon: Icons.public_rounded,
                          isLoading: _cargandoPaises,
                          helperText: "${paisesDisponibles.length} países disponibles vía API",
                          errorText: _errorDe('pais'),
                          onSelected: (v) {
                            _limpiarErrorSiCoincide('pais');
                            final opt = MexicoLocations.resolverPaisOption(v);
                            _cpDebounce?.cancel();
                            setState(() {
                              _paisSeleccionado = opt.nombre;
                              _paisIso2 = opt.iso2;
                              _estadoDomicilio = "";
                              _estadosApi = [];
                              _municipiosApi = [];
                              _coloniasApi = [];
                              _municipioSeleccionado = null;
                              _coloniaSeleccionada = null;
                              _coloniasFiltradasPorCp = false;
                              _cpCtrl.clear();
                            });
                            _cargarEstadosPorPais(opt.nombre, iso2: opt.iso2);
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: ValueKey('reg_cp_$_paisIso2'),
                          controller: _cpCtrl,
                          focusNode: _cpFocus,
                          keyboardType: esMexicoDomicilio
                              ? TextInputType.number
                              : TextInputType.text,
                          textCapitalization: esMexicoDomicilio
                              ? TextCapitalization.none
                              : TextCapitalization.characters,
                          inputFormatters: InputSecurityValidator.codigoPostalFormatters(
                            esMexico: esMexicoDomicilio,
                          ),
                          onChanged: (valor) {
                            _limpiarErrorSiCoincide('cp');
                            _onCodigoPostalChanged(valor);
                          },
                          decoration: InputDecoration(
                            labelText: "Código Postal (C.P.) *",
                            prefixIcon: const Icon(Icons.markunread_mailbox_outlined),
                            errorText: _errorDe('cp'),
                            errorMaxLines: 2,
                            helperText: esMexicoDomicilio
                                ? "Al ingresar los 5 dígitos se detectan Estado, Municipio y Colonias."
                                : "Ingresa el código postal (3 a 12 caracteres, ej. 90210, M5V 3L9, 28001).",
                            helperMaxLines: 2,
                            suffixIcon: _buscandoCp
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    ),
                                  )
                                : _coloniasFiltradasPorCp
                                    ? const Icon(
                                        Icons.check_circle_outline,
                                        color: AppColors.success,
                                      )
                                    : IconButton(
                                        tooltip: "Buscar código postal",
                                        icon: const Icon(Icons.search_rounded),
                                        onPressed: () {
                                          final cp = _cpCtrl.text.trim();
                                          if (cp.length >= 3) {
                                            _buscarCodigoPostal(cp);
                                          }
                                        },
                                      ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SearchableCatalogField(
                          key: ValueKey(
                            'reg_estado_${_paisIso2}_${estadosDisponibles.length}_$estadoActualValido',
                          ),
                          value: estadoActualValido,
                          items: estadosDisponibles,
                          labelText: esMexicoDomicilio ? "Estado *" : "Estado / Provincia *",
                          sheetTitle: esMexicoDomicilio
                              ? "Selecciona un estado"
                              : "Selecciona estado o provincia",
                          searchHint: "Buscar estado o provincia...",
                          prefixIcon: Icons.map_outlined,
                          isLoading: _cargandoEstados,
                          allowCustom: estadosDisponibles.isEmpty,
                          emptyMessage: "Este país no tiene subdivisiones registradas en el catálogo",
                          errorText: _errorDe('estado'),
                          helperText: _cargandoEstados
                              ? "Cargando estados de $_paisSeleccionado desde la API..."
                              : "${estadosDisponibles.length} estados/provincias disponibles",
                          onSelected: (v) {
                            _limpiarErrorSiCoincide('estado');
                            setState(() {
                              _estadoDomicilio = v;
                              _coloniasFiltradasPorCp = false;
                              _coloniasApi = [];
                              _municipiosApi = [];
                              _municipioSeleccionado = null;
                              _coloniaSeleccionada = null;
                            });
                            _cargarMunicipiosYColoniasPorEstado(v);
                          },
                        ),
                        const SizedBox(height: 12),
                        SearchableCatalogField(
                          key: ValueKey(
                            'reg_municipio_${_paisIso2}_${_estadoDomicilio}_${municipiosDisponibles.length}_$municipioActualValido',
                          ),
                          value: municipioActualValido,
                          items: municipiosDisponibles,
                          labelText: esMexicoDomicilio
                              ? "Municipio / Alcaldía *"
                              : "Ciudad / Municipio *",
                          sheetTitle: esMexicoDomicilio
                              ? "Selecciona un municipio o alcaldía"
                              : "Selecciona ciudad o municipio",
                          searchHint: "Buscar ciudad o municipio...",
                          prefixIcon: Icons.account_balance_outlined,
                          isLoading: _cargandoMunicipios,
                          allowCustom: true,
                          emptyMessage: "Sin ciudades registradas para esta región",
                          errorText: _errorDe('municipio'),
                          helperText: _cargandoMunicipios
                              ? "Cargando ciudades de $_estadoDomicilio desde la API..."
                              : "${municipiosDisponibles.length} ciudades disponibles en $_estadoDomicilio",
                          onSelected: (v) {
                            _limpiarErrorSiCoincide('municipio');
                            setState(() {
                              _municipioSeleccionado = v;
                              _coloniasFiltradasPorCp = false;
                              _coloniasApi = [];
                              _coloniaSeleccionada = null;
                            });
                            _cargarColoniasPorMunicipio(_estadoDomicilio, v);
                          },
                        ),
                        const SizedBox(height: 12),
                        SearchableCatalogField(
                          key: ValueKey(
                            'reg_colonia_${_paisIso2}_${_estadoDomicilio}_${_municipioSeleccionado}_${coloniasDisponibles.length}_$coloniaActualValida',
                          ),
                          value: coloniaActualValida,
                          items: coloniasDisponibles,
                          labelText: esMexicoDomicilio
                              ? "Colonia *"
                              : "Colonia / Barrio / Localidad *",
                          sheetTitle: esMexicoDomicilio
                              ? "Selecciona una colonia"
                              : "Selecciona o escribe tu barrio / localidad",
                          searchHint: esMexicoDomicilio
                              ? "Buscar colonia..."
                              : "Buscar o escribir barrio / localidad...",
                          prefixIcon: Icons.location_on_outlined,
                          isLoading: _cargandoColonias,
                          allowCustom: true,
                          emptyMessage: esMexicoDomicilio
                              ? "No se encontraron colonias"
                              : "Escribe tu colonia, barrio o localidad arriba",
                          errorText: _errorDe('colonia'),
                          helperText: _cargandoColonias
                              ? "Cargando colonias desde la API..."
                              : _coloniasFiltradasPorCp
                                  ? "${_coloniasApi.length} localidades detectadas para el C.P. ${_cpCtrl.text.trim()}"
                                  : coloniasDisponibles.isNotEmpty
                                      ? "${coloniasDisponibles.length} colonias disponibles"
                                      : "Toca para escribir tu colonia, barrio o sector",
                          onSelected: (v) {
                            _limpiarErrorSiCoincide('colonia');
                            setState(() => _coloniaSeleccionada = v);
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _calleCtrl,
                          focusNode: _calleFocus,
                          inputFormatters: InputSecurityValidator.textoSeguroFormatters(100),
                          onChanged: (_) => _limpiarErrorSiCoincide('calle'),
                          decoration: InputDecoration(
                            labelText: "Calle *",
                            errorText: _errorDe('calle'),
                            errorMaxLines: 2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _numExtCtrl,
                                focusNode: _numExtFocus,
                                inputFormatters: InputSecurityValidator.numeroDomicilioFormatters,
                                onChanged: (_) => _limpiarErrorSiCoincide('numExt'),
                                decoration: InputDecoration(
                                  labelText: "No. Exterior *",
                                  errorText: _errorDe('numExt'),
                                  errorMaxLines: 2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _numIntCtrl,
                                focusNode: _numIntFocus,
                                inputFormatters: InputSecurityValidator.numeroDomicilioFormatters,
                                onChanged: (_) => _limpiarErrorSiCoincide('numInt'),
                                decoration: InputDecoration(
                                  labelText: "No. Interior (opc.)",
                                  errorText: _errorDe('numInt'),
                                  errorMaxLines: 2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // PASO 4
                Step(
                  title: const Text("Ocupación"),
                  subtitle: const Text("Ocupación e ingresos mensuales"),
                  isActive: _currentStep >= 3,
                  state: _currentStep > 3 ? StepState.complete : StepState.indexed,
                  content: Form(
                    key: _step4Key,
                    autovalidateMode: AutovalidateMode.disabled,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 6),
                        OccupationSelectorField(
                          controller: _ocupacionCtrl,
                          labelText: "Ocupación *",
                          errorText: _errorDe('ocupacion'),
                          onChanged: () => _limpiarErrorSiCoincide('ocupacion'),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _empresaCtrl,
                          focusNode: _empresaFocus,
                          textCapitalization: TextCapitalization.words,
                          inputFormatters: InputSecurityValidator.textoSeguroFormatters(120),
                          onChanged: (_) => _limpiarErrorSiCoincide('empresa'),
                          decoration: InputDecoration(
                            labelText: "Empresa / Lugar de trabajo (opcional)",
                            prefixIcon: const Icon(Icons.business_outlined),
                            errorText: _errorDe('empresa'),
                            errorMaxLines: 2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<double>(
                          initialValue: _ingresoMensualSeleccionado,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: "Rango de Ingreso Mensual (MXN) *",
                            prefixIcon: const Icon(Icons.attach_money_rounded),
                            errorText: _errorDe('ingresoMensual'),
                            errorMaxLines: 2,
                          ),
                          items: RangosSalario.opciones
                              .map(
                                (rango) => DropdownMenuItem<double>(
                                  value: rango.valorRepresentativo,
                                  child: Text(rango.etiqueta),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            _limpiarErrorSiCoincide('ingresoMensual');
                            setState(() => _ingresoMensualSeleccionado = v);
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                // PASO 5: REVISIÓN PASO POR PASO (1 sección a la vez)
                Step(
                  title: const Text("Revisión Paso por Paso"),
                  subtitle: Text(
                    "Bloque ${_reviewSubStep + 1} de 4 — Confirma cada sección",
                  ),
                  isActive: _currentStep >= 4,
                  state: StepState.indexed,
                  content: _SeccionRevisionPasoAPaso(
                    subStep: _reviewSubStep,
                    nombreCompleto: [
                      _nombreCtrl.text.trim(),
                      _segundoNombreCtrl.text.trim(),
                      _apellidoPaternoCtrl.text.trim(),
                      _apellidoMaternoCtrl.text.trim(),
                    ].where((e) => e.isNotEmpty).join(' '),
                    fechaNacimiento: _fechaNacimiento != null
                        ? _formatearFechaVisible(_fechaNacimiento!)
                        : '',
                    sexo: _sexo == 'M'
                        ? 'Masculino'
                        : (_sexo == 'F' ? 'Femenino' : 'Otro'),
                    estadoCivil: _estadoCivil,
                    curp: _curpCtrl.text.trim().toUpperCase(),
                    rfc: _rfcCtrl.text.trim().toUpperCase(),
                    correo: _correoCtrl.text.trim().toLowerCase(),
                    telefonoMovil: _telefonoMovilCtrl.text.trim(),
                    telefonoAlt: _telefonoAltCtrl.text.trim(),
                    pais: _paisSeleccionado,
                    codigoPostal: _cpCtrl.text.trim(),
                    estado: _estadoDomicilio,
                    municipio: _municipioSeleccionado ?? '',
                    colonia: _coloniaSeleccionada ?? '',
                    calleYNumeros: [
                      _calleCtrl.text.trim(),
                      "Ext. ${_numExtCtrl.text.trim()}",
                      if (_numIntCtrl.text.trim().isNotEmpty)
                        "Int. ${_numIntCtrl.text.trim()}",
                    ].join(', '),
                    ocupacion: _ocupacionCtrl.text.trim(),
                    empresa: _empresaCtrl.text.trim(),
                    ingresoEtiqueta: _ingresoMensualSeleccionado != null
                        ? RangosSalario.etiquetaDeMonto(_ingresoMensualSeleccionado!)
                        : '',
                    onEditarSeccion: () {
                      setState(() {
                        _campoErrorActivo = null;
                        _mensajeErrorActivo = null;
                        _regresarARevision = true;
                        _currentStep = _reviewSubStep;
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
      ),
    );
  }
}

class _IndicadoresPassword extends StatelessWidget {
  final String password;
  final List<String> faltantes;

  const _IndicadoresPassword({
    required this.password,
    required this.faltantes,
  });

  @override
  Widget build(BuildContext context) {
    final reglas = [
      ("Entre 8 y 12 caracteres", password.length >= 8 && password.length <= 12),
      ("Una letra mayúscula", RegExp(r'[A-ZÁÉÍÓÚÜÑ]').hasMatch(password)),
      ("Una letra minúscula", RegExp(r'[a-záéíóúüñ]').hasMatch(password)),
      ("Un número", RegExp(r'\d').hasMatch(password)),
      ("Un carácter especial (!@#\$%)", RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=/\\\[\];~`]').hasMatch(password)),
    ];

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariantOf(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: reglas.map((r) {
          final cumple = r.$2;
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                cumple ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                size: 14,
                color: cumple ? AppColors.success : AppColors.textMutedOf(context),
              ),
              const SizedBox(width: 4),
              Text(
                r.$1,
                style: TextStyle(
                  fontSize: 11,
                  color: cumple
                      ? AppColors.highlightOf(context)
                      : AppColors.textSecondaryOf(context),
                  fontWeight: cumple ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _DatoCopiable extends StatelessWidget {
  final String etiqueta;
  final String valor;

  const _DatoCopiable({required this.etiqueta, required this.valor});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(etiqueta, style: TextStyle(fontSize: 11, color: AppColors.textSecondaryOf(context))),
              Text(
                valor,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
            ],
          ),
        ),
        IconButton(
          icon: Icon(Icons.copy_rounded, size: 18, color: AppColors.accentOf(context)),
          tooltip: "Copiar",
          onPressed: () {
            Clipboard.setData(ClipboardData(text: valor));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("$etiqueta copiado al portapapeles")),
            );
          },
        ),
      ],
    );
  }
}

class _SeccionRevisionPasoAPaso extends StatelessWidget {
  final int subStep;
  final String nombreCompleto;
  final String fechaNacimiento;
  final String sexo;
  final String estadoCivil;
  final String curp;
  final String rfc;
  final String correo;
  final String telefonoMovil;
  final String telefonoAlt;
  final String pais;
  final String codigoPostal;
  final String estado;
  final String municipio;
  final String colonia;
  final String calleYNumeros;
  final String ocupacion;
  final String empresa;
  final String ingresoEtiqueta;
  final VoidCallback onEditarSeccion;

  const _SeccionRevisionPasoAPaso({
    required this.subStep,
    required this.nombreCompleto,
    required this.fechaNacimiento,
    required this.sexo,
    required this.estadoCivil,
    required this.curp,
    required this.rfc,
    required this.correo,
    required this.telefonoMovil,
    required this.telefonoAlt,
    required this.pais,
    required this.codigoPostal,
    required this.estado,
    required this.municipio,
    required this.colonia,
    required this.calleYNumeros,
    required this.ocupacion,
    required this.empresa,
    required this.ingresoEtiqueta,
    required this.onEditarSeccion,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accentOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);

    final (String tituloSeccion, IconData iconoSeccion, List<(String, String)> filas) =
        switch (subStep) {
      0 => (
          "1. Datos Personales e Identificación",
          Icons.person_outline_rounded,
          [
            ("Nombre completo", nombreCompleto),
            ("Fecha de nacimiento", fechaNacimiento),
            ("Sexo / Estado civil", "$sexo · $estadoCivil"),
            ("CURP", curp),
            ("RFC", rfc),
          ],
        ),
      1 => (
          "2. Contacto y Seguridad",
          Icons.contact_mail_outlined,
          [
            ("Correo electrónico", correo),
            ("Teléfono móvil", telefonoMovil),
            if (telefonoAlt.isNotEmpty) ("Teléfono alternativo", telefonoAlt),
            ("Contraseña bancaria", "Configurada (8 a 12 caracteres)"),
            ("Activación de cuenta", "Clave de 6 dígitos por correo"),
          ],
        ),
      2 => (
          "3. Domicilio del Titular",
          Icons.home_outlined,
          [
            ("País", pais),
            ("Código Postal", codigoPostal),
            ("Estado", estado),
            ("Ciudad / Municipio", municipio),
            ("Colonia", colonia),
            ("Calle y número", calleYNumeros),
          ],
        ),
      _ => (
          "4. Ocupación e Ingresos",
          Icons.work_outline_rounded,
          [
            ("Ocupación", ocupacion),
            ("Empresa / Lugar de trabajo", empresa.isEmpty ? "No especificada" : empresa),
            ("Ingreso mensual", ingresoEtiqueta),
          ],
        ),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariantOf(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  "Revisión ${subStep + 1} de 4",
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: onEditarSeccion,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text("Editar"),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: (subStep + 1) / 4,
              minHeight: 5,
              backgroundColor: AppColors.borderOf(context).withValues(alpha: 0.4),
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(iconoSeccion, size: 18, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tituloSeccion,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            "Verifica esta sección antes de avanzar a la siguiente.",
            style: TextStyle(fontSize: 12, color: textSecondary),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < filas.length; i++) ...[
            if (i > 0) const Divider(height: 16),
            _FilaRevision(etiqueta: filas[i].$1, valor: filas[i].$2),
          ],
        ],
      ),
    );
  }
}

class _FilaRevision extends StatelessWidget {
  final String etiqueta;
  final String valor;

  const _FilaRevision({required this.etiqueta, required this.valor});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            etiqueta,
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondaryOf(context),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 5,
          child: Text(
            valor.isEmpty ? "—" : valor,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimaryOf(context),
            ),
          ),
        ),
      ],
    );
  }
}
