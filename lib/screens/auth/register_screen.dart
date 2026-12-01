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
      setState(() => _fechaNacimiento = seleccionada);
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

  bool _validarPasoActual(int step) {
    switch (step) {
      case 0:
        if (_fechaNacimiento == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.danger,
              content: Text("Selecciona tu fecha de nacimiento."),
            ),
          );
          return false;
        }
        if (!_esMayorDeEdad(_fechaNacimiento!)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.danger,
              content: Text("Debes ser mayor de 18 años para abrir una cuenta."),
            ),
          );
          return false;
        }
        return _step1Key.currentState?.validate() ?? false;
      case 1:
        return _step2Key.currentState?.validate() ?? false;
      case 2:
        return _step3Key.currentState?.validate() ?? false;
      case 3:
        return _step4Key.currentState?.validate() ?? false;
      default:
        return false;
    }
  }

  void _onStepContinue() {
    if (!_validarPasoActual(_currentStep)) return;
    if (_currentStep < 3) {
      setState(() => _currentStep++);
    } else {
      _enviarRegistro();
    }
  }

  void _onStepCancel() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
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
      await auth.iniciarSesion(correo, password);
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
                  onStepContinue: auth.isLoading ? null : _onStepContinue,
                  onStepCancel: auth.isLoading ? null : _onStepCancel,
                  onStepTapped: (step) {
                    if (step < _currentStep) {
                      setState(() => _currentStep = step);
                    }
                  },
                  controlsBuilder: (context, details) {
                    final esUltimo = _currentStep == 3;
                    return Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: auth.isLoading ? null : details.onStepContinue,
                              child: auth.isLoading && esUltimo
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
                                  : Text(esUltimo ? "Finalizar Registro" : "Continuar"),
                            ),
                          ),
                          const SizedBox(width: 12),
                          OutlinedButton(
                            onPressed: auth.isLoading ? null : details.onStepCancel,
                            child: Text(_currentStep == 0 ? "Cancelar" : "Atrás"),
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
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _nombreCtrl,
                          textCapitalization: TextCapitalization.words,
                          inputFormatters: InputSecurityValidator.soloLetrasFormatters(50),
                          onChanged: (_) => _actualizarSugerenciaCurpYRfc(),
                          decoration: const InputDecoration(
                            labelText: "Nombre *",
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (v) => _validarSoloLetras(v, "nombre"),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _segundoNombreCtrl,
                          textCapitalization: TextCapitalization.words,
                          inputFormatters: InputSecurityValidator.soloLetrasFormatters(50),
                          onChanged: (_) => _actualizarSugerenciaCurpYRfc(),
                          decoration: const InputDecoration(
                            labelText: "Segundo Nombre (opcional)",
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (v) => _validarSoloLetras(v, "segundo nombre", obligatorio: false),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _apellidoPaternoCtrl,
                          textCapitalization: TextCapitalization.words,
                          inputFormatters: InputSecurityValidator.soloLetrasFormatters(50),
                          onChanged: (_) => _actualizarSugerenciaCurpYRfc(),
                          decoration: const InputDecoration(
                            labelText: "Apellido Paterno *",
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                          validator: (v) => _validarSoloLetras(v, "apellido paterno"),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _apellidoMaternoCtrl,
                          textCapitalization: TextCapitalization.words,
                          inputFormatters: InputSecurityValidator.soloLetrasFormatters(50),
                          onChanged: (_) => _actualizarSugerenciaCurpYRfc(),
                          decoration: const InputDecoration(
                            labelText: "Apellido Materno (opcional)",
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                          validator: (v) => _validarSoloLetras(v, "apellido materno", obligatorio: false),
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: _seleccionarFechaNacimiento,
                          borderRadius: BorderRadius.circular(12),
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: "Fecha de Nacimiento * (Mayor de 18 años)",
                              prefixIcon: Icon(Icons.cake_outlined),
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
                          textCapitalization: TextCapitalization.characters,
                          maxLength: 18,
                          autocorrect: false,
                          enableSuggestions: false,
                          inputFormatters: InputSecurityValidator.alnumFiscalFormatters(18),
                          decoration: const InputDecoration(
                            labelText: "CURP * (18 caracteres)",
                            helperText:
                                "Sugerida según tus datos; verifícala o ajústala con tu constancia RENAPO.",
                            helperMaxLines: 2,
                            prefixIcon: Icon(Icons.fingerprint_rounded),
                            counterText: "",
                          ),
                          validator: (v) => CurpRfcValidator.validarCurp(
                            v,
                            _fechaNacimiento,
                            _sexo,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _rfcCtrl,
                          textCapitalization: TextCapitalization.characters,
                          maxLength: 13,
                          autocorrect: false,
                          enableSuggestions: false,
                          inputFormatters: InputSecurityValidator.alnumFiscalFormatters(13),
                          decoration: const InputDecoration(
                            labelText: "RFC * (12 o 13 caracteres)",
                            hintText: "Ej. RAMC980515XXX",
                            helperText:
                                "Se precalculan los primeros 10 caracteres; completa los 3 dígitos de tu homoclave del SAT.",
                            helperMaxLines: 2,
                            prefixIcon: Icon(Icons.assignment_ind_outlined),
                            counterText: "",
                          ),
                          validator: (v) => CurpRfcValidator.validarRfc(v, _fechaNacimiento),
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
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _correoCtrl,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          enableSuggestions: false,
                          inputFormatters: InputSecurityValidator.emailFormatters,
                          decoration: const InputDecoration(
                            labelText: "Correo Electrónico *",
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          validator: InputSecurityValidator.validarCorreoSeguro,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _telefonoMovilCtrl,
                          keyboardType: TextInputType.phone,
                          maxLength: 10,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: const InputDecoration(
                            labelText: "Teléfono Móvil * (10 dígitos)",
                            prefixIcon: Icon(Icons.phone_android_rounded),
                            counterText: "",
                          ),
                          validator: (v) {
                            if (v == null || !RegExp(r'^\d{10}$').hasMatch(v.trim())) {
                              return "Debe contener exactamente 10 dígitos";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _telefonoAltCtrl,
                          keyboardType: TextInputType.phone,
                          maxLength: 10,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: const InputDecoration(
                            labelText: "Teléfono Alternativo (opcional, 10 dígitos)",
                            prefixIcon: Icon(Icons.phone_outlined),
                            counterText: "",
                          ),
                          validator: (v) {
                            final t = v?.trim() ?? '';
                            if (t.isEmpty) return null;
                            if (!RegExp(r'^\d{10}$').hasMatch(t)) {
                              return "Si se ingresa, debe tener 10 dígitos";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _passwordCtrl,
                          obscureText: _obscurePass,
                          autocorrect: false,
                          enableSuggestions: false,
                          maxLength: 12,
                          inputFormatters: [
                            FilteringTextInputFormatter.deny(RegExp(r'[\x00-\x1F\x7F]')),
                          ],
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            labelText: "Contraseña Bancaria * (8 a 12 caracteres)",
                            counterText: "",
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(_obscurePass ? Icons.visibility_off : Icons.visibility),
                              onPressed: () => setState(() => _obscurePass = !_obscurePass),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return "La contraseña es obligatoria";
                            final falt = CurpRfcValidator.obtenerRequisitosPasswordFaltantes(v);
                            if (falt.isNotEmpty) {
                              return "Falta: ${falt.join(', ')}";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 10),
                        _IndicadoresPassword(
                          password: _passwordCtrl.text,
                          faltantes: faltantesPass,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _confirmarPasswordCtrl,
                          obscureText: _obscureConfirm,
                          autocorrect: false,
                          enableSuggestions: false,
                          maxLength: 12,
                          inputFormatters: [
                            FilteringTextInputFormatter.deny(RegExp(r'[\x00-\x1F\x7F]')),
                          ],
                          decoration: InputDecoration(
                            labelText: "Confirmar Contraseña *",
                            counterText: "",
                            prefixIcon: const Icon(Icons.lock_reset_rounded),
                            suffixIcon: IconButton(
                              icon: Icon(_obscureConfirm ? Icons.visibility_off : Icons.visibility),
                              onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                            ),
                          ),
                          validator: (v) {
                            if (v != _passwordCtrl.text) {
                              return "Las contraseñas no coinciden";
                            }
                            return null;
                          },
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
                    autovalidateMode: AutovalidateMode.onUserInteraction,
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
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? "Selecciona un país"
                              : null,
                          onSelected: (v) {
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
                          keyboardType: esMexicoDomicilio
                              ? TextInputType.number
                              : TextInputType.text,
                          textCapitalization: esMexicoDomicilio
                              ? TextCapitalization.none
                              : TextCapitalization.characters,
                          inputFormatters: InputSecurityValidator.codigoPostalFormatters(
                            esMexico: esMexicoDomicilio,
                          ),
                          onChanged: _onCodigoPostalChanged,
                          decoration: InputDecoration(
                            labelText: "Código Postal (C.P.) *",
                            prefixIcon: const Icon(Icons.markunread_mailbox_outlined),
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
                          validator: (v) => InputSecurityValidator.validarCodigoPostal(
                            v,
                            esMexico: esMexicoDomicilio,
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
                          helperText: _cargandoEstados
                              ? "Cargando estados de $_paisSeleccionado desde la API..."
                              : "${estadosDisponibles.length} estados/provincias disponibles",
                          validator: (v) => InputSecurityValidator.validarTextoSeguro(
                            v,
                            "El estado",
                            max: 100,
                          ),
                          onSelected: (v) {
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
                          helperText: _cargandoMunicipios
                              ? "Cargando ciudades de $_estadoDomicilio desde la API..."
                              : "${municipiosDisponibles.length} ciudades disponibles en $_estadoDomicilio",
                          validator: (v) => InputSecurityValidator.validarTextoSeguro(
                            v,
                            esMexicoDomicilio ? "El municipio" : "La ciudad",
                            max: 100,
                          ),
                          onSelected: (v) {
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
                          helperText: _cargandoColonias
                              ? "Cargando colonias desde la API..."
                              : _coloniasFiltradasPorCp
                                  ? "${_coloniasApi.length} localidades detectadas para el C.P. ${_cpCtrl.text.trim()}"
                                  : coloniasDisponibles.isNotEmpty
                                      ? "${coloniasDisponibles.length} colonias disponibles"
                                      : "Toca para escribir tu colonia, barrio o sector",
                          validator: (v) => InputSecurityValidator.validarTextoSeguro(
                            v,
                            "La colonia",
                            max: 100,
                          ),
                          onSelected: (v) {
                            setState(() => _coloniaSeleccionada = v);
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _calleCtrl,
                          inputFormatters: InputSecurityValidator.textoSeguroFormatters(100),
                          decoration: const InputDecoration(labelText: "Calle *"),
                          validator: (v) =>
                              InputSecurityValidator.validarTextoSeguro(v, "La calle", max: 100),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _numExtCtrl,
                                inputFormatters: InputSecurityValidator.numeroDomicilioFormatters,
                                decoration: const InputDecoration(labelText: "No. Exterior *"),
                                validator: (v) =>
                                    InputSecurityValidator.validarNumeroDomicilio(v, "El No. Exterior"),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _numIntCtrl,
                                inputFormatters: InputSecurityValidator.numeroDomicilioFormatters,
                                decoration: const InputDecoration(labelText: "No. Interior (opc.)"),
                                validator: (v) => InputSecurityValidator.validarNumeroDomicilio(
                                  v,
                                  "El No. Interior",
                                  obligatorio: false,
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
                  state: StepState.indexed,
                  content: Form(
                    key: _step4Key,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 6),
                        OccupationSelectorField(
                          controller: _ocupacionCtrl,
                          labelText: "Ocupación *",
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _empresaCtrl,
                          textCapitalization: TextCapitalization.words,
                          inputFormatters: InputSecurityValidator.textoSeguroFormatters(120),
                          decoration: const InputDecoration(
                            labelText: "Empresa / Lugar de trabajo (opcional)",
                            prefixIcon: Icon(Icons.business_outlined),
                          ),
                          validator: (v) => InputSecurityValidator.validarTextoSeguro(
                            v,
                            "La empresa",
                            min: 2,
                            max: 120,
                            obligatorio: false,
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<double>(
                          initialValue: _ingresoMensualSeleccionado,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: "Rango de Ingreso Mensual (MXN) *",
                            prefixIcon: Icon(Icons.attach_money_rounded),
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
                            setState(() => _ingresoMensualSeleccionado = v);
                          },
                          validator: (v) =>
                              v == null ? "Selecciona un rango salarial" : null,
                        ),
                      ],
                    ),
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
