import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/mexico_locations.dart';
import '../../core/constants/salary_ranges.dart';
import '../../core/utils/curp_rfc_validator.dart';
import '../../core/utils/input_security_validator.dart';
import '../../core/widgets/glass_widgets.dart';
import '../../core/widgets/occupation_selector.dart';
import '../../core/widgets/searchable_catalog_field.dart';
import '../../models/account_models.dart';
import '../../models/auth_models.dart';
import '../../providers/account_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/payment_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/biometric_service.dart';
import '../../services/storage_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _cargandoInicial = false;
  bool _biometriaDisponible = false;
  bool _biometriaActiva = false;
  String _etiquetaBiometria = "Rostro / Biometría";
  String _metodo2faPreferido = 'TOTP';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      setState(() => _cargandoInicial = true);
      await context.read<AuthProvider>().cargarPerfil();
      await _cargarEstadoBiometria();
      if (mounted) setState(() => _cargandoInicial = false);
    });
  }

  Future<void> _cargarEstadoBiometria() async {
    final authPref = context.read<AuthProvider>().metodo2faPreferido;
    final metodoPreferido = (authPref == 'EMAIL' || authPref == 'TOTP')
        ? authPref
        : await StorageService.obtenerMetodo2faPreferido();
    if (kIsWeb) {
      if (mounted) {
        setState(() => _metodo2faPreferido = metodoPreferido);
      }
      return;
    }
    final disponible = await BiometricService.estaDisponibleEnDispositivo();
    final activa = await StorageService.esBiometriaHabilitada();
    final etiqueta = disponible
        ? await BiometricService.obtenerEtiquetaBiometria()
        : "Rostro / Biometría";
    if (!mounted) return;
    setState(() {
      _metodo2faPreferido = metodoPreferido;
      _biometriaDisponible = disponible;
      _biometriaActiva = activa && disponible;
      _etiquetaBiometria = etiqueta;
    });
  }

  Future<void> _cambiarBiometria(bool activar) async {
    if (kIsWeb) return;
    if (!activar) {
      await StorageService.desactivarBiometria();
      if (!mounted) return;
      setState(() => _biometriaActiva = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("$_etiquetaBiometria desactivado en este dispositivo.")),
      );
      return;
    }

    if (!_biometriaDisponible) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.warning,
          content: Text(
            "Configura primero tu rostro o huella digital en los ajustes de seguridad del dispositivo.",
          ),
        ),
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    final correo = (auth.perfil?.correo ?? auth.correoUsuario ?? '').trim();
    if (correo.isEmpty) return;

    final passCtrl = TextEditingController();
    bool obscurePass = true;
    final passwordIngresada = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              const Icon(Icons.face_rounded),
              const SizedBox(width: 10),
              Expanded(child: Text("Activar $_etiquetaBiometria")),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Ingresa tu contraseña bancaria actual para vincular el acceso biométrico en este dispositivo.",
                style: TextStyle(fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: passCtrl,
                obscureText: obscurePass,
                maxLength: 72,
                decoration: InputDecoration(
                  labelText: "Contraseña bancaria",
                  counterText: "",
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(obscurePass ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setDialogState(() => obscurePass = !obscurePass),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text("Cancelar"),
            ),
            ElevatedButton(
              onPressed: () {
                final val = passCtrl.text;
                if (val.isEmpty) return;
                Navigator.of(ctx).pop(val);
              },
              child: const Text("Continuar"),
            ),
          ],
        ),
      ),
    );
    passCtrl.dispose();

    if (!mounted || passwordIngresada == null || passwordIngresada.isEmpty) return;

    final res = await BiometricService.autenticar(
      motivo: "Confirma tu identidad para activar $_etiquetaBiometria",
    );
    if (!mounted) return;

    if (res.autenticado) {
      await StorageService.guardarConfiguracionBiometrica(
        correo: correo,
        password: passwordIngresada,
      );
      if (!mounted) return;
      setState(() => _biometriaActiva = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          content: Text("$_etiquetaBiometria activado para ingresar y autorizar pagos."),
        ),
      );
    } else if (res.mensajeError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(res.mensajeError!),
        ),
      );
    }
  }

  void _abrirModalEditarPerfil(ClientePerfil perfil) {
    final formKey = GlobalKey<FormState>();
    final nombreCtrl = TextEditingController(text: perfil.nombre);
    final segundoNombreCtrl = TextEditingController(text: perfil.segundoNombre ?? '');
    final apellidoPatCtrl = TextEditingController(text: perfil.apellidoPaterno);
    final apellidoMatCtrl = TextEditingController(text: perfil.apellidoMaterno ?? '');
    final correoCtrl = TextEditingController(text: perfil.correo);
    final telMovilCtrl = TextEditingController(text: perfil.telefonoMovil);
    final telAltCtrl = TextEditingController(text: perfil.telefonoAlternativo ?? '');
    final calleCtrl = TextEditingController(text: perfil.direccion?.calle ?? '');
    final numExtCtrl = TextEditingController(text: perfil.direccion?.numeroExterior ?? '');
    final numIntCtrl = TextEditingController(text: perfil.direccion?.numeroInterior ?? '');
    final cpCtrl = TextEditingController(text: perfil.direccion?.codigoPostal ?? '');
    final ocupacionCtrl = TextEditingController(text: perfil.informacionLaboral?.ocupacion ?? '');
    final empresaCtrl = TextEditingController(text: perfil.informacionLaboral?.empresa ?? '');
    double? ingresoRangoSeleccionado = RangosSalario.resolverValorParaMonto(
      perfil.informacionLaboral?.ingresoMensual,
    );

    String paisSeleccionado = (perfil.direccion?.pais ?? '').trim();
    if (paisSeleccionado.isEmpty) paisSeleccionado = "México";
    var paisOptionActual = MexicoLocations.resolverPaisOption(paisSeleccionado);
    paisSeleccionado = paisOptionActual.nombre;
    String paisIso2 = paisOptionActual.iso2;

    String estadoSeleccionado = (perfil.direccion?.estado ?? '').trim();
    if (estadoSeleccionado.isEmpty && paisIso2 == 'MX') {
      estadoSeleccionado = "Ciudad de México";
    }
    List<PaisApiOption> paisesApiModal = [];
    List<String> estadosApiModal = [];

    String municipioSeleccionado = (perfil.direccion?.municipio ?? '').trim();
    String coloniaSeleccionada = (perfil.direccion?.colonia ?? '').trim();

    List<String> municipiosApiModal = [];
    List<String> coloniasApiModal = [];
    bool buscandoCpModal = false;
    bool cargandoPaisesModal = false;
    bool cargandoEstadosModal = false;
    bool cargandoMunicipiosModal = false;
    bool cargandoColoniasModal = false;
    bool coloniasDeCpModal = false;
    bool cargaInicialUbicacionHecha = false;
    Timer? cpDebounceModal;

    List<String> obtenerPaisesModal() {
      final base = (paisesApiModal.isNotEmpty
              ? paisesApiModal
              : MexicoLocations.paisesPorDefecto)
          .map((p) => p.nombre)
          .toList();
      if (paisSeleccionado.isNotEmpty && !base.contains(paisSeleccionado)) {
        base.insert(0, paisSeleccionado);
      }
      return base;
    }

    List<String> obtenerEstadosModal(String estadoActual) {
      final base = [...estadosApiModal];
      if (estadoActual.isNotEmpty && !base.contains(estadoActual)) {
        base.insert(0, estadoActual);
      }
      return base;
    }

    List<String> obtenerMunicipiosModal(String munActual) {
      final base = [...municipiosApiModal];
      if (munActual.isNotEmpty && !base.contains(munActual)) {
        base.insert(0, munActual);
      }
      return base;
    }

    List<String> obtenerColoniasModal(String colActual) {
      final base = [...coloniasApiModal];
      if (colActual.isNotEmpty && !base.contains(colActual)) {
        base.insert(0, colActual);
      }
      return base;
    }

    String estadoCivil = perfil.estadoCivil;
    const estadosCiviles = ["Soltero", "Casado", "Divorciado", "Viudo", "Concubinato"];
    if (!estadosCiviles.contains(estadoCivil)) {
      estadoCivil = "Soltero";
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final auth = ctx.watch<AuthProvider>();

            Future<void> cargarColoniasMunicipioModal(
              String estado,
              String municipio, {
              String? colPreferida,
            }) async {
              final paisActual = paisSeleccionado;
              final isoActual = paisIso2;
              setModalState(() {
                cargandoColoniasModal = true;
                coloniasDeCpModal = false;
              });
              final colonias =
                  await MexicoLocations.consultarColoniasPorMunicipioApi(
                estado,
                municipio,
                pais: paisActual,
                iso2: isoActual,
              );
              if (!ctx.mounted ||
                  paisSeleccionado != paisActual ||
                  estadoSeleccionado != estado ||
                  municipioSeleccionado != municipio) {
                return;
              }
              setModalState(() {
                cargandoColoniasModal = false;
                coloniasApiModal = colonias;
                if (colPreferida != null &&
                    colPreferida.isNotEmpty &&
                    colonias.contains(colPreferida)) {
                  coloniaSeleccionada = colPreferida;
                } else if (colonias.isNotEmpty &&
                    !colonias.contains(coloniaSeleccionada)) {
                  coloniaSeleccionada = colonias.first;
                }
              });
            }

            Future<void> cargarMunicipiosModal(
              String estado, {
              String? munPreferido,
              String? colPreferida,
              bool cargarColonias = true,
            }) async {
              final paisActual = paisSeleccionado;
              final isoActual = paisIso2;
              setModalState(() {
                cargandoMunicipiosModal = true;
                if (cargarColonias) {
                  cargandoColoniasModal = true;
                  coloniasDeCpModal = false;
                }
              });
              final municipios =
                  await MexicoLocations.consultarMunicipiosPorEstadoApi(
                estado,
                pais: paisActual,
                iso2: isoActual,
              );
              if (!ctx.mounted ||
                  paisSeleccionado != paisActual ||
                  estadoSeleccionado != estado) {
                return;
              }

              final mun = (munPreferido != null &&
                      munPreferido.isNotEmpty &&
                      municipios.contains(munPreferido))
                  ? munPreferido
                  : (municipios.isNotEmpty
                      ? municipios.first
                      : (munPreferido ?? ''));

              setModalState(() {
                cargandoMunicipiosModal = false;
                municipiosApiModal = municipios;
                municipioSeleccionado = mun;
              });

              if (cargarColonias && !coloniasDeCpModal) {
                if (mun.isNotEmpty) {
                  await cargarColoniasMunicipioModal(
                    estado,
                    mun,
                    colPreferida: colPreferida,
                  );
                } else if (ctx.mounted) {
                  setModalState(() => cargandoColoniasModal = false);
                }
              }
            }

            Future<void> cargarEstadosModal(
              String pais, {
              String? iso2,
              String? estadoPreferido,
              String? munPreferido,
              String? colPreferida,
            }) async {
              final option = MexicoLocations.resolverPaisOption(pais, iso2: iso2);
              setModalState(() => cargandoEstadosModal = true);
              final estados = await MexicoLocations.consultarEstadosApi(
                pais: option.nombre,
                iso2: option.iso2,
              );
              if (!ctx.mounted || paisSeleccionado != pais) return;

              final estElegido = (estadoPreferido != null &&
                      estadoPreferido.isNotEmpty &&
                      estados.contains(estadoPreferido))
                  ? estadoPreferido
                  : (estados.isNotEmpty
                      ? estados.first
                      : (estadoPreferido ?? ''));

              setModalState(() {
                cargandoEstadosModal = false;
                estadosApiModal = estados;
                estadoSeleccionado = estElegido;
              });

              if (estElegido.isNotEmpty) {
                await cargarMunicipiosModal(
                  estElegido,
                  munPreferido: munPreferido,
                  colPreferida: colPreferida,
                );
              } else {
                setModalState(() {
                  cargandoMunicipiosModal = false;
                  cargandoColoniasModal = false;
                });
              }
            }

            Future<void> buscarCpEnModal(
              String valor, {
              bool conservarColonia = false,
            }) async {
              final cpLimpio = valor.trim();
              final esMx = MexicoLocations.esPaisMexico(
                paisSeleccionado,
                iso2: paisIso2,
              );
              if ((esMx && cpLimpio.length != 5) ||
                  (!esMx && cpLimpio.length < 3)) {
                if (coloniasDeCpModal) {
                  setModalState(() => coloniasDeCpModal = false);
                  if (municipioSeleccionado.isNotEmpty) {
                    await cargarColoniasMunicipioModal(
                      estadoSeleccionado,
                      municipioSeleccionado,
                      colPreferida:
                          conservarColonia ? coloniaSeleccionada : null,
                    );
                  }
                }
                return;
              }

              final paisActual = paisSeleccionado;
              setModalState(() => buscandoCpModal = true);
              final res = await MexicoLocations.consultarCodigoPostal(
                cpLimpio,
                pais: paisActual,
                iso2: paisIso2,
              );
              if (!ctx.mounted ||
                  cpCtrl.text.trim() != cpLimpio ||
                  paisSeleccionado != paisActual) {
                return;
              }

              setModalState(() {
                buscandoCpModal = false;
                if (res != null && res.colonias.isNotEmpty) {
                  if (res.estado.isNotEmpty) {
                    estadoSeleccionado = res.estado;
                    if (!estadosApiModal.contains(estadoSeleccionado)) {
                      estadosApiModal = [estadoSeleccionado, ...estadosApiModal];
                    }
                  }
                  municipiosApiModal = res.municipios;
                  if (!conservarColonia) {
                    if (res.municipio != null && res.municipio!.isNotEmpty) {
                      municipioSeleccionado = res.municipio!;
                    } else if (res.municipios.isNotEmpty) {
                      municipioSeleccionado = res.municipios.first;
                    }
                  } else if (municipioSeleccionado.isNotEmpty &&
                      !municipiosApiModal.contains(municipioSeleccionado) &&
                      res.municipios.isNotEmpty) {
                    municipiosApiModal = [
                      municipioSeleccionado,
                      ...res.municipios,
                    ];
                  }
                  coloniasApiModal = res.colonias;
                  coloniasDeCpModal = true;
                  if (!conservarColonia ||
                      !coloniasApiModal.contains(coloniaSeleccionada)) {
                    coloniaSeleccionada = res.colonias.first;
                  }
                } else {
                  coloniasDeCpModal = false;
                }
              });
            }

            if (!cargaInicialUbicacionHecha) {
              cargaInicialUbicacionHecha = true;
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                if (!ctx.mounted) return;
                setModalState(() {
                  cargandoPaisesModal = true;
                  cargandoEstadosModal = true;
                });
                final paises = await MexicoLocations.consultarPaisesApi();
                if (!ctx.mounted) return;
                final optActual =
                    MexicoLocations.resolverPaisOption(paisSeleccionado);
                setModalState(() {
                  cargandoPaisesModal = false;
                  paisesApiModal = paises;
                  paisIso2 = optActual.iso2;
                });

                await cargarEstadosModal(
                  paisSeleccionado,
                  iso2: paisIso2,
                  estadoPreferido: estadoSeleccionado,
                  munPreferido: municipioSeleccionado,
                  colPreferida: coloniaSeleccionada,
                );
                if (!ctx.mounted) return;
                if (cpCtrl.text.trim().length >= 3) {
                  await buscarCpEnModal(cpCtrl.text, conservarColonia: true);
                }
              });
            }

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.88,
              minChildSize: 0.5,
              maxChildSize: 0.95,
              builder: (_, scrollController) {
                return GlassSheet(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: 20,
                      right: 20,
                      top: 16,
                      bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                    ),
                    child: Form(
                      key: formKey,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      child: ListView(
                        controller: scrollController,
                        children: [
                          Center(
                            child: Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: AppColors.borderOf(ctx),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        const SizedBox(height: 14),
                        const Text(
                          "Editar Información del Perfil",
                          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: nombreCtrl,
                          inputFormatters: InputSecurityValidator.soloLetrasFormatters(50),
                          decoration: const InputDecoration(labelText: "Nombre *"),
                          validator: (v) => InputSecurityValidator.validarSoloLetras(
                            v,
                            "nombre",
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: segundoNombreCtrl,
                          inputFormatters: InputSecurityValidator.soloLetrasFormatters(50),
                          decoration: const InputDecoration(labelText: "Segundo Nombre"),
                          validator: (v) => InputSecurityValidator.validarSoloLetras(
                            v,
                            "segundo nombre",
                            obligatorio: false,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: apellidoPatCtrl,
                          inputFormatters: InputSecurityValidator.soloLetrasFormatters(50),
                          decoration: const InputDecoration(labelText: "Apellido Paterno *"),
                          validator: (v) => InputSecurityValidator.validarSoloLetras(
                            v,
                            "apellido paterno",
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: apellidoMatCtrl,
                          inputFormatters: InputSecurityValidator.soloLetrasFormatters(50),
                          decoration: const InputDecoration(labelText: "Apellido Materno"),
                          validator: (v) => InputSecurityValidator.validarSoloLetras(
                            v,
                            "apellido materno",
                            obligatorio: false,
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: estadoCivil,
                          decoration: const InputDecoration(labelText: "Estado Civil *"),
                          items: estadosCiviles
                              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => estadoCivil = v);
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          initialValue: "Mexicana",
                          readOnly: true,
                          decoration: const InputDecoration(
                            labelText: "Nacionalidad",
                            prefixIcon: Icon(Icons.flag_outlined),
                            suffixIcon: Icon(Icons.lock_outline, size: 18),
                            helperText: "Fijada en Mexicana por validación oficial de CURP.",
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: correoCtrl,
                          keyboardType: TextInputType.emailAddress,
                          inputFormatters: InputSecurityValidator.emailFormatters,
                          decoration: const InputDecoration(labelText: "Correo Electrónico *"),
                          validator: InputSecurityValidator.validarCorreoSeguro,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: telMovilCtrl,
                          keyboardType: TextInputType.phone,
                          maxLength: 10,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          decoration: const InputDecoration(
                            labelText: "Teléfono Móvil *",
                            counterText: "",
                          ),
                          validator: (v) =>
                              (v == null || !RegExp(r'^\d{10}$').hasMatch(v.trim()))
                                  ? "10 dígitos exactos"
                                  : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: telAltCtrl,
                          keyboardType: TextInputType.phone,
                          maxLength: 10,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          decoration: const InputDecoration(
                            labelText: "Teléfono Alternativo",
                            counterText: "",
                          ),
                          validator: (v) {
                            final t = (v ?? '').trim();
                            if (t.isNotEmpty && !RegExp(r'^\d{10}$').hasMatch(t)) {
                              return "Debe contener 10 dígitos";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 18),
                        const Text("Domicilio", style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 10),
                        SearchableCatalogField(
                          key: ValueKey('prof_pais_${obtenerPaisesModal().length}_$paisSeleccionado'),
                          value: paisSeleccionado,
                          items: obtenerPaisesModal(),
                          labelText: "País *",
                          sheetTitle: "Selecciona un país",
                          searchHint: "Buscar país...",
                          prefixIcon: Icons.public_rounded,
                          isLoading: cargandoPaisesModal,
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? "Obligatorio" : null,
                          onSelected: (v) {
                            final opt = MexicoLocations.resolverPaisOption(v);
                            cpDebounceModal?.cancel();
                            setModalState(() {
                              paisSeleccionado = opt.nombre;
                              paisIso2 = opt.iso2;
                              estadoSeleccionado = '';
                              estadosApiModal = [];
                              municipiosApiModal = [];
                              coloniasApiModal = [];
                              municipioSeleccionado = '';
                              coloniaSeleccionada = '';
                              coloniasDeCpModal = false;
                              cpCtrl.clear();
                            });
                            cargarEstadosModal(opt.nombre, iso2: opt.iso2);
                          },
                        ),
                        const SizedBox(height: 12),
                        Builder(
                          builder: (_) {
                            final esMxModal = MexicoLocations.esPaisMexico(
                              paisSeleccionado,
                              iso2: paisIso2,
                            );
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextFormField(
                                  key: ValueKey('prof_cp_$paisIso2'),
                                  controller: cpCtrl,
                                  keyboardType: esMxModal
                                      ? TextInputType.number
                                      : TextInputType.text,
                                  textCapitalization: esMxModal
                                      ? TextCapitalization.none
                                      : TextCapitalization.characters,
                                  inputFormatters:
                                      InputSecurityValidator.codigoPostalFormatters(
                                    esMexico: esMxModal,
                                  ),
                                  onChanged: (v) {
                                    cpDebounceModal?.cancel();
                                    cpDebounceModal = Timer(
                                      Duration(milliseconds: esMxModal ? 250 : 600),
                                      () => buscarCpEnModal(v),
                                    );
                                  },
                                  decoration: InputDecoration(
                                    labelText: "C.P. *",
                                    suffixIcon: buscandoCpModal
                                        ? const Padding(
                                            padding: EdgeInsets.all(12),
                                            child: SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(strokeWidth: 2),
                                            ),
                                          )
                                        : coloniasApiModal.isNotEmpty
                                            ? const Icon(
                                                Icons.check_circle_outline,
                                                color: AppColors.success,
                                              )
                                            : null,
                                  ),
                                  validator: (v) =>
                                      InputSecurityValidator.validarCodigoPostal(
                                    v,
                                    esMexico: esMxModal,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                SearchableCatalogField(
                                  key: ValueKey(
                                    'prof_estado_${paisIso2}_${estadosApiModal.length}_$estadoSeleccionado',
                                  ),
                                  value: estadoSeleccionado,
                                  items: obtenerEstadosModal(estadoSeleccionado),
                                  labelText: esMxModal ? "Estado *" : "Estado / Provincia *",
                                  sheetTitle: "Selecciona estado o provincia",
                                  searchHint: "Buscar estado...",
                                  prefixIcon: Icons.map_outlined,
                                  isLoading: cargandoEstadosModal,
                                  allowCustom: estadosApiModal.isEmpty,
                                  validator: (v) =>
                                      InputSecurityValidator.validarTextoSeguro(
                                    v,
                                    "El estado",
                                    max: 100,
                                  ),
                                  onSelected: (v) {
                                    setModalState(() {
                                      estadoSeleccionado = v;
                                      coloniasDeCpModal = false;
                                      coloniasApiModal = [];
                                      municipiosApiModal = [];
                                      municipioSeleccionado = '';
                                      coloniaSeleccionada = '';
                                    });
                                    cargarMunicipiosModal(v);
                                  },
                                ),
                                const SizedBox(height: 12),
                                SearchableCatalogField(
                                  key: ValueKey(
                                    'prof_municipio_${paisIso2}_${estadoSeleccionado}_${municipiosApiModal.length}_$municipioSeleccionado',
                                  ),
                                  value: municipioSeleccionado,
                                  items: obtenerMunicipiosModal(municipioSeleccionado),
                                  labelText: esMxModal
                                      ? "Municipio / Alcaldía *"
                                      : "Ciudad / Municipio *",
                                  sheetTitle: "Selecciona ciudad o municipio",
                                  searchHint: "Buscar ciudad o municipio...",
                                  prefixIcon: Icons.account_balance_outlined,
                                  isLoading: cargandoMunicipiosModal,
                                  allowCustom: true,
                                  helperText: cargandoMunicipiosModal
                                      ? "Cargando ciudades de $estadoSeleccionado..."
                                      : "${obtenerMunicipiosModal(municipioSeleccionado).length} ciudades disponibles",
                                  validator: (v) =>
                                      InputSecurityValidator.validarTextoSeguro(
                                    v,
                                    esMxModal ? "El municipio" : "La ciudad",
                                    max: 100,
                                  ),
                                  onSelected: (v) {
                                    setModalState(() {
                                      municipioSeleccionado = v;
                                      coloniasDeCpModal = false;
                                      coloniasApiModal = [];
                                      coloniaSeleccionada = '';
                                    });
                                    cargarColoniasMunicipioModal(estadoSeleccionado, v);
                                  },
                                ),
                                const SizedBox(height: 12),
                                SearchableCatalogField(
                                  key: ValueKey(
                                    'prof_colonia_${paisIso2}_${estadoSeleccionado}_${municipioSeleccionado}_${coloniasApiModal.length}_$coloniaSeleccionada',
                                  ),
                                  value: coloniaSeleccionada,
                                  items: obtenerColoniasModal(coloniaSeleccionada),
                                  labelText: esMxModal
                                      ? "Colonia *"
                                      : "Colonia / Barrio / Localidad *",
                                  sheetTitle: "Selecciona o escribe tu barrio / colonia",
                                  searchHint: "Buscar o escribir colonia/barrio...",
                                  prefixIcon: Icons.location_on_outlined,
                                  isLoading: cargandoColoniasModal,
                                  allowCustom: true,
                                  helperText: cargandoColoniasModal
                                      ? "Cargando colonias desde la API..."
                                      : coloniasDeCpModal
                                          ? "${coloniasApiModal.length} localidades detectadas para el C.P. ${cpCtrl.text.trim()}"
                                          : "${obtenerColoniasModal(coloniaSeleccionada).length} opciones disponibles",
                                  validator: (v) =>
                                      InputSecurityValidator.validarTextoSeguro(
                                    v,
                                    "La colonia",
                                    max: 100,
                                  ),
                                  onSelected: (v) {
                                    setModalState(() => coloniaSeleccionada = v);
                                  },
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: calleCtrl,
                          inputFormatters: InputSecurityValidator.textoSeguroFormatters(100),
                          decoration: const InputDecoration(labelText: "Calle *"),
                          validator: (v) => InputSecurityValidator.validarTextoSeguro(
                            v,
                            "La calle",
                            min: 2,
                            max: 100,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: numExtCtrl,
                                inputFormatters:
                                    InputSecurityValidator.numeroDomicilioFormatters,
                                decoration:
                                    const InputDecoration(labelText: "No. Exterior *"),
                                validator: (v) =>
                                    InputSecurityValidator.validarNumeroDomicilio(
                                  v,
                                  "El número exterior",
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: numIntCtrl,
                                inputFormatters:
                                    InputSecurityValidator.numeroDomicilioFormatters,
                                decoration:
                                    const InputDecoration(labelText: "No. Interior"),
                                validator: (v) =>
                                    InputSecurityValidator.validarNumeroDomicilio(
                                  v,
                                  "El número interior",
                                  obligatorio: false,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        const Text("Ocupación", style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 10),
                        OccupationSelectorField(
                          controller: ocupacionCtrl,
                          labelText: "Ocupación *",
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: empresaCtrl,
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
                          initialValue: ingresoRangoSeleccionado,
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
                            setModalState(() => ingresoRangoSeleccionado = v);
                          },
                          validator: (v) =>
                              v == null ? "Selecciona un rango salarial" : null,
                        ),
                        const SizedBox(height: 22),
                        ElevatedButton(
                          onPressed: auth.isLoading
                              ? null
                              : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  final payload = <String, dynamic>{
                                    'nombre': InputSecurityValidator.limpiar(nombreCtrl.text),
                                    if (InputSecurityValidator.limpiar(segundoNombreCtrl.text)
                                        .isNotEmpty)
                                      'segundoNombre': InputSecurityValidator.limpiar(
                                        segundoNombreCtrl.text,
                                      ),
                                    'apellidoPaterno':
                                        InputSecurityValidator.limpiar(apellidoPatCtrl.text),
                                    if (InputSecurityValidator.limpiar(apellidoMatCtrl.text)
                                        .isNotEmpty)
                                      'apellidoMaterno': InputSecurityValidator.limpiar(
                                        apellidoMatCtrl.text,
                                      ),
                                    'fechaNacimiento': perfil.fechaNacimiento,
                                    'sexo': perfil.sexo,
                                    'estadoCivil': estadoCivil,
                                    'nacionalidad': 'Mexicana',
                                    'correo': correoCtrl.text.trim().toLowerCase(),
                                    'telefonoMovil': telMovilCtrl.text.trim(),
                                    if (telAltCtrl.text.trim().isNotEmpty)
                                      'telefonoAlternativo': telAltCtrl.text.trim(),
                                    'direccion': {
                                      'calle': InputSecurityValidator.limpiar(calleCtrl.text),
                                      'numeroExterior':
                                          InputSecurityValidator.limpiar(numExtCtrl.text),
                                      if (InputSecurityValidator.limpiar(numIntCtrl.text)
                                          .isNotEmpty)
                                        'numeroInterior':
                                            InputSecurityValidator.limpiar(numIntCtrl.text),
                                      'colonia': coloniaSeleccionada,
                                      'municipio': municipioSeleccionado,
                                      'estado': estadoSeleccionado,
                                      'codigoPostal':
                                          InputSecurityValidator.limpiar(cpCtrl.text),
                                      'pais': paisSeleccionado,
                                    },
                                    'informacionLaboral': {
                                      'ingresoMensual': ingresoRangoSeleccionado ?? 0.0,
                                      'ocupacion': InputSecurityValidator.limpiar(ocupacionCtrl.text),
                                      if (InputSecurityValidator.limpiar(empresaCtrl.text).isNotEmpty)
                                        'empresa': InputSecurityValidator.limpiar(empresaCtrl.text),
                                    },
                                  };

                                  final ok = await context.read<AuthProvider>().actualizarPerfil(payload);
                                  if (!ctx.mounted) return;
                                  Navigator.of(ctx).pop();
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      backgroundColor: ok ? AppColors.success : AppColors.danger,
                                      content: Text(
                                        ok
                                            ? "Perfil actualizado correctamente."
                                            : (context.read<AuthProvider>().errorMessage ??
                                                "No se pudo actualizar el perfil."),
                                      ),
                                    ),
                                  );
                                },
                          child: auth.isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Text("Guardar Cambios"),
                        ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _abrirModalCambiarPassword() {
    final formKey = GlobalKey<FormState>();
    final actualCtrl = TextEditingController();
    final nuevaCtrl = TextEditingController();
    final confirmarCtrl = TextEditingController();
    bool obsActual = true;
    bool obsNueva = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final auth = ctx.watch<AuthProvider>();
            return GlassSheet(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 24,
                  right: 24,
                  top: 20,
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
                ),
                child: Form(
                  key: formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          "Cambiar Contraseña Bancaria",
                          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: actualCtrl,
                          obscureText: obsActual,
                          decoration: InputDecoration(
                            labelText: "Contraseña Actual *",
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(obsActual ? Icons.visibility_off : Icons.visibility),
                              onPressed: () => setModalState(() => obsActual = !obsActual),
                            ),
                          ),
                          validator: (v) => (v == null || v.isEmpty) ? "Obligatorio" : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: nuevaCtrl,
                          obscureText: obsNueva,
                          maxLength: 12,
                          onChanged: (_) => setModalState(() {}),
                          decoration: InputDecoration(
                            labelText: "Nueva Contraseña * (8 a 12 caracteres)",
                            counterText: "",
                            prefixIcon: const Icon(Icons.vpn_key_outlined),
                            suffixIcon: IconButton(
                              icon: Icon(obsNueva ? Icons.visibility_off : Icons.visibility),
                              onPressed: () => setModalState(() => obsNueva = !obsNueva),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return "Obligatorio";
                            final falt = CurpRfcValidator.obtenerRequisitosPasswordFaltantes(v);
                            if (falt.isNotEmpty) return "Falta: ${falt.join(', ')}";
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: confirmarCtrl,
                          obscureText: true,
                          maxLength: 12,
                          decoration: const InputDecoration(
                            labelText: "Confirmar Nueva Contraseña *",
                            counterText: "",
                            prefixIcon: Icon(Icons.lock_reset_rounded),
                          ),
                          validator: (v) =>
                              v != nuevaCtrl.text ? "Las contraseñas no coinciden" : null,
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: auth.isLoading
                              ? null
                              : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  final ok = await context.read<AuthProvider>().cambiarPassword(
                                        actualCtrl.text,
                                        nuevaCtrl.text,
                                      );
                                  if (!ctx.mounted) return;
                                  Navigator.of(ctx).pop();
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      backgroundColor: ok ? AppColors.success : AppColors.danger,
                                      content: Text(
                                        ok
                                            ? "Contraseña actualizada correctamente."
                                            : (context.read<AuthProvider>().errorMessage ??
                                                "Error al cambiar la contraseña."),
                                      ),
                                    ),
                                  );
                                },
                          child: auth.isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Text("Actualizar Contraseña"),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _abrirModalReconfigurarTotp() {
    final passwordCtrl = TextEditingController();
    final codigoCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    TotpSetupData? setupData;
    String? errorLocal;
    bool cargandoLocal = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Row(
              children: [
                Icon(Icons.phonelink_lock_rounded, color: AppColors.accent),
                SizedBox(width: 10),
                Expanded(child: Text("App de Autenticación")),
              ],
            ),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (setupData == null) ...[
                      Text(
                        "Para generar una nueva clave para Google o Microsoft Authenticator, confirma primero tu contraseña actual.",
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondaryOf(ctx),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: passwordCtrl,
                        obscureText: true,
                        maxLength: 12,
                        decoration: const InputDecoration(
                          labelText: "Contraseña Actual *",
                          counterText: "",
                          prefixIcon: Icon(Icons.lock_outline_rounded),
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.isEmpty)
                            ? "Ingresa tu contraseña actual"
                            : null,
                      ),
                    ] else ...[
                      Text(
                        "Escanea este código QR en tu app autenticadora o copia la clave manual, e ingresa el código de 6 dígitos resultante:",
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondaryOf(ctx),
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: QrImageView(
                            data: setupData!.otpauthUri,
                            version: QrVersions.auto,
                            size: 165,
                            backgroundColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: SelectableText(
                              setupData!.secretoManual,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: "Copiar clave",
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(
                                  text: setupData!.secretoManual
                                      .replaceAll(' ', ''),
                                ),
                              );
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                  content: Text("Clave copiada al portapapeles."),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: codigoCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: "Código de 6 dígitos *",
                          counterText: "",
                          prefixIcon: Icon(Icons.pin_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().length != 6) {
                            return "Ingresa los 6 dígitos de tu app";
                          }
                          return null;
                        },
                      ),
                    ],
                    if (errorLocal != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorLocal!,
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: cargandoLocal ? null : () => Navigator.of(ctx).pop(),
                child: const Text("Cancelar"),
              ),
              ElevatedButton(
                onPressed: cargandoLocal
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        final authProv = ctx.read<AuthProvider>();
                        final notifProv = ctx.read<NotificationProvider>();
                        setDialogState(() {
                          cargandoLocal = true;
                          errorLocal = null;
                        });

                        if (setupData == null) {
                          final data = await authProv.iniciarReconfiguracionTotp(
                            passwordCtrl.text,
                          );
                          if (!ctx.mounted) return;
                          setDialogState(() {
                            cargandoLocal = false;
                            if (data != null) {
                              setupData = data;
                            } else {
                              errorLocal = authProv.errorMessage ??
                                  "No se pudo validar tu contraseña.";
                            }
                          });
                        } else {
                          final ok = await authProv.confirmarReconfiguracionTotp(
                            codigoCtrl.text.trim(),
                          );
                          if (!ctx.mounted) return;
                          if (ok) {
                            await notifProv.agregarNotificacion(
                              titulo: "App autenticadora actualizada",
                              mensaje:
                                  "Se vinculó correctamente una nueva app de autenticación TOTP a tu cuenta.",
                              tipo: 'success',
                            );
                            if (!ctx.mounted) return;
                            Navigator.of(ctx).pop();
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                backgroundColor: AppColors.success,
                                content: Text(
                                  "App de autenticación vinculada correctamente.",
                                ),
                              ),
                            );
                          } else {
                            setDialogState(() {
                              cargandoLocal = false;
                              errorLocal = authProv.errorMessage ??
                                  "Código incorrecto o expirado.";
                            });
                          }
                        }
                      },
                child: cargandoLocal
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        setupData == null
                            ? "Generar nuevo QR"
                            : "Confirmar y Vincular",
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmarDesactivarCuenta() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.danger),
            SizedBox(width: 10),
            Expanded(child: Text("Desactivar Cuenta Bancaria")),
          ],
        ),
        content: const Text(
          "Esta acción desactivará tu cuenta bancaria y cerrará tu sesión actual. ¿Deseas continuar?",
          style: TextStyle(fontSize: 14, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final ok = await context.read<AuthProvider>().desactivarCuenta();
              if (!mounted) return;
              if (ok) {
                context.read<AccountProvider>().limpiar();
                context.read<PaymentProvider>().limpiar();
                Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Cuenta desactivada correctamente.")),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: AppColors.danger,
                    content: Text(
                      context.read<AuthProvider>().errorMessage ??
                          "No se pudo desactivar la cuenta.",
                    ),
                  ),
                );
              }
            },
            child: const Text("Desactivar"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final perfil = auth.perfil;
    final accent = AppColors.accentOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Mi Perfil y Seguridad"),
        actions: const [ThemeToggleButton()],
      ),
      body: _cargandoInicial && perfil == null
          ? const Center(child: CircularProgressIndicator())
          : perfil == null
              ? Center(
                  child: GlassCard(
                    margin: const EdgeInsets.all(24),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.person_off_outlined, size: 48, color: AppColors.textMutedOf(context)),
                        const SizedBox(height: 12),
                        Text(
                          "No fue posible cargar la información del perfil.",
                          style: TextStyle(color: textPrimary),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton(
                          onPressed: () => auth.cargarPerfil(),
                          child: const Text("Reintentar"),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Tarjeta de Identidad Bancaria
                          GlassCard(
                            borderRadius: 22,
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 26,
                                      backgroundColor: accent.withValues(alpha: 0.14),
                                      child: Icon(Icons.person_rounded, color: accent, size: 28),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            perfil.nombreCompleto,
                                            style: TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.bold,
                                              color: textPrimary,
                                            ),
                                          ),
                                          Text(
                                            perfil.correo,
                                            style: TextStyle(fontSize: 13, color: textSecondary),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 24),
                                Text(
                                  "Identidad Bancaria",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _PerfilFila(etiqueta: "CURP", valor: perfil.curp),
                                _PerfilFila(etiqueta: "RFC", valor: perfil.rfc),
                                _PerfilFila(etiqueta: "Fecha de nacimiento", valor: perfil.fechaNacimiento),
                                _PerfilFila(
                                  etiqueta: "Sexo",
                                  valor: perfil.sexo == 'M'
                                      ? 'Masculino'
                                      : (perfil.sexo == 'F' ? 'Femenino' : 'Otro'),
                                ),
                                _PerfilFila(etiqueta: "Estado civil", valor: perfil.estadoCivil),
                                _PerfilFila(etiqueta: "Nacionalidad", valor: perfil.nacionalidad),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Tarjeta de Contacto, Domicilio e Información Laboral
                          GlassCard(
                            borderRadius: 22,
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        "Contacto, Domicilio y Ocupación",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          color: textPrimary,
                                        ),
                                      ),
                                    ),
                                    TextButton.icon(
                                      onPressed: () => _abrirModalEditarPerfil(perfil),
                                      icon: const Icon(Icons.edit_outlined, size: 18),
                                      label: const Text("Editar Información"),
                                    ),
                                  ],
                                ),
                                const Divider(height: 18),
                                _PerfilFila(etiqueta: "Teléfono móvil", valor: perfil.telefonoMovil),
                                if (perfil.telefonoAlternativo != null &&
                                    perfil.telefonoAlternativo!.isNotEmpty)
                                  _PerfilFila(
                                    etiqueta: "Teléfono alternativo",
                                    valor: perfil.telefonoAlternativo!,
                                  ),
                                if (perfil.direccion != null)
                                  _PerfilFila(
                                    etiqueta: "Dirección",
                                    valor:
                                        "${perfil.direccion!.calle} #${perfil.direccion!.numeroExterior}"
                                        "${perfil.direccion!.numeroInterior != null && perfil.direccion!.numeroInterior!.isNotEmpty ? ' Int. ${perfil.direccion!.numeroInterior}' : ''}, "
                                        "${perfil.direccion!.colonia}, ${perfil.direccion!.municipio}, "
                                        "${perfil.direccion!.estado}, C.P. ${perfil.direccion!.codigoPostal}, ${perfil.direccion!.pais}",
                                  ),
                                if (perfil.informacionLaboral != null) ...[
                                  _PerfilFila(
                                    etiqueta: "Ocupación",
                                    valor: perfil.informacionLaboral!.ocupacion,
                                  ),
                                  if (perfil.informacionLaboral!.empresa != null &&
                                      perfil.informacionLaboral!.empresa!.trim().isNotEmpty)
                                    _PerfilFila(
                                      etiqueta: "Empresa",
                                      valor: perfil.informacionLaboral!.empresa!,
                                    ),
                                  _PerfilFila(
                                    etiqueta: "Rango salarial",
                                    valor: RangosSalario.etiquetaDeMonto(
                                      perfil.informacionLaboral!.ingresoMensual,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Tarjeta de Apariencia y Seguridad
                          GlassCard(
                            borderRadius: 22,
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  "Apariencia y Seguridad",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  secondary: Icon(
                                    themeProvider.isDarkMode
                                        ? Icons.dark_mode_rounded
                                        : Icons.light_mode_rounded,
                                    color: accent,
                                  ),
                                  title: Text(
                                    "Modo Oscuro",
                                    style: TextStyle(fontWeight: FontWeight.w600, color: textPrimary),
                                  ),
                                  subtitle: Text(
                                    themeProvider.isDarkMode
                                        ? "Cristal oscuro activado"
                                        : "Cristal claro activado",
                                    style: TextStyle(fontSize: 12, color: textSecondary),
                                  ),
                                  value: themeProvider.isDarkMode,
                                  onChanged: (val) => themeProvider.setDarkMode(val),
                                ),
                                if (!kIsWeb) ...[
                                  const Divider(height: 18),
                                  SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    secondary: Icon(Icons.face_rounded, color: accent),
                                    title: Text(
                                      "Acceso con $_etiquetaBiometria",
                                      style: TextStyle(fontWeight: FontWeight.w600, color: textPrimary),
                                    ),
                                    subtitle: Text(
                                      !_biometriaDisponible
                                          ? "Configura rostro o huella en los ajustes de tu dispositivo"
                                          : _biometriaActiva
                                              ? "Activo para ingresar y autorizar pagos/recargas"
                                              : "Actívalo para ingresar y autorizar pagos sin escribir tu contraseña",
                                      style: TextStyle(fontSize: 12, color: textSecondary),
                                    ),
                                    value: _biometriaActiva,
                                    onChanged: _cambiarBiometria,
                                  ),
                                ],
                                const Divider(height: 18),
                                Text(
                                  "Método de verificación 2FA preferido",
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "Elige cómo recibir o generar el segundo factor al iniciar sesión",
                                  style: TextStyle(fontSize: 12, color: textSecondary),
                                ),
                                const SizedBox(height: 10),
                                SegmentedButton<String>(
                                  segments: const [
                                    ButtonSegment<String>(
                                      value: 'TOTP',
                                      icon: Icon(Icons.phonelink_lock_rounded, size: 17),
                                      label: Text("App Autenticadora"),
                                    ),
                                    ButtonSegment<String>(
                                      value: 'EMAIL',
                                      icon: Icon(Icons.mark_email_read_outlined, size: 17),
                                      label: Text("Correo"),
                                    ),
                                  ],
                                  selected: {auth.metodo2faPreferido == 'EMAIL' ? 'EMAIL' : _metodo2faPreferido},
                                  onSelectionChanged: auth.isLoading
                                      ? null
                                      : (sel) async {
                                          final elegido = sel.first;
                                          final anterior = _metodo2faPreferido;
                                          setState(() => _metodo2faPreferido = elegido);
                                          final ok = await context
                                              .read<AuthProvider>()
                                              .actualizarMetodo2faPreferido(elegido);
                                          if (!context.mounted) return;
                                          if (!ok) {
                                            setState(() => _metodo2faPreferido = anterior);
                                          }
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              backgroundColor: ok ? AppColors.success : AppColors.danger,
                                              content: Text(
                                                ok
                                                    ? (elegido == 'EMAIL'
                                                        ? "Método 2FA guardado: Código por Correo Electrónico."
                                                        : "Método 2FA guardado: App de Autenticación (TOTP).")
                                                    : (context.read<AuthProvider>().errorMessage ??
                                                        "No fue posible guardar tu preferencia."),
                                              ),
                                            ),
                                          );
                                        },
                                ),
                                const Divider(height: 18),
                                Row(
                                  children: [
                                    Icon(Icons.phonelink_lock_rounded, color: accent, size: 22),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            "App de Autenticación (TOTP)",
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: textPrimary,
                                            ),
                                          ),
                                          Text(
                                            auth.totpHabilitado
                                                ? "Vinculada (Google/Microsoft Authenticator)"
                                                : "Pendiente de vinculación",
                                            style: TextStyle(fontSize: 12, color: textSecondary),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Chip(
                                      label: Text(
                                        auth.totpHabilitado ? "Activa" : "Pendiente",
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: auth.totpHabilitado
                                              ? AppColors.incomeColorOf(context)
                                              : AppColors.warning,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed: _abrirModalReconfigurarTotp,
                                  icon: const Icon(Icons.qr_code_2_rounded),
                                  label: const Text("Reconfigurar App de Autenticación"),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed: _abrirModalCambiarPassword,
                                  icon: const Icon(Icons.lock_reset_rounded),
                                  label: const Text("Cambiar Contraseña"),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.danger,
                                    side: const BorderSide(color: AppColors.danger),
                                  ),
                                  onPressed: _confirmarDesactivarCuenta,
                                  icon: const Icon(Icons.no_accounts_rounded),
                                  label: const Text("Desactivar Cuenta Bancaria"),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
    );
  }
}

class _PerfilFila extends StatelessWidget {
  final String etiqueta;
  final String valor;

  const _PerfilFila({required this.etiqueta, required this.valor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              etiqueta,
              style: TextStyle(fontSize: 12, color: AppColors.textSecondaryOf(context)),
            ),
          ),
          Expanded(
            child: Text(
              valor,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
