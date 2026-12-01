import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/glass_widgets.dart';
import '../../providers/auth_provider.dart';

/// Pantalla de confirmación de cuenta bancaria recién registrada mediante clave enviada al correo.
class ConfirmAccountScreen extends StatefulWidget {
  final String nombre;
  final String correo;
  final String password;
  final String? numeroCuenta;
  final String? clabe;

  const ConfirmAccountScreen({
    super.key,
    required this.nombre,
    required this.correo,
    required this.password,
    this.numeroCuenta,
    this.clabe,
  });

  @override
  State<ConfirmAccountScreen> createState() => _ConfirmAccountScreenState();
}

class _ConfirmAccountScreenState extends State<ConfirmAccountScreen> {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  int _segundosRestantes = 300;
  int _segundosReenvio = 30;
  Timer? _timer;
  bool _verificando = false;

  @override
  void initState() {
    super.initState();
    _iniciarTemporizador();
  }

  void _iniciarTemporizador() {
    _timer?.cancel();
    setState(() {
      _segundosRestantes = 300;
      _segundosReenvio = 30;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        if (_segundosRestantes > 0) {
          _segundosRestantes--;
        }
        if (_segundosReenvio > 0) {
          _segundosReenvio--;
        }
      });
      if (_segundosRestantes <= 0 && _segundosReenvio <= 0) {
        t.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _codigoIngresado => _controllers.map((c) => c.text).join();

  void _aplicarCodigo(String texto) {
    final soloDigitos = texto.replaceAll(RegExp(r'\D'), '');
    if (soloDigitos.isEmpty) return;

    for (int i = 0; i < 6 && i < soloDigitos.length; i++) {
      _controllers[i].text = soloDigitos[i];
    }
    setState(() {});
    if (soloDigitos.length >= 6) {
      _focusNodes[5].requestFocus();
    }
  }

  Future<void> _pegarDesdePortapapeles() async {
    final data = await Clipboard.getData('text/plain');
    final texto = data?.text ?? '';
    final digitos = texto.replaceAll(RegExp(r'\D'), '');
    if (digitos.length < 6) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.warning,
          content: Text("No se encontró una clave de 6 dígitos en el portapapeles."),
        ),
      );
      return;
    }
    _aplicarCodigo(digitos);
    await _confirmarCuenta();
  }

  Future<void> _confirmarCuenta() async {
    if (_verificando) return;

    final codigo = _codigoIngresado;
    if (codigo.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Ingresa los 6 dígitos de la clave enviada a tu correo."),
        ),
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    if (auth.ticketTemporal2fa == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.warning,
          content: Text("Primero solicita el envío de la clave a tu correo electrónico."),
        ),
      );
      return;
    }

    setState(() => _verificando = true);
    final exito = await auth.verificar2fa(
      codigo,
      forzarCierre: true,
      metodo2fa: 'EMAIL',
    );
    if (!mounted) return;
    setState(() => _verificando = false);

    if (exito) {
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(auth.errorMessage ?? "La clave ingresada es incorrecta o expiró."),
        ),
      );
    }
  }

  Future<void> _reenviarClave({bool ignorarEspera = false}) async {
    if (!ignorarEspera && _segundosReenvio > 0) return;

    final auth = context.read<AuthProvider>();
    final bool ok;
    if (auth.ticketTemporal2fa != null) {
      ok = await auth.reenviar2fa(metodo2fa: 'EMAIL');
    } else {
      ok = await auth.iniciarSesion(
        widget.correo,
        widget.password,
        metodo2fa: 'EMAIL',
      );
    }

    if (!mounted) return;
    if (ok) {
      _iniciarTemporizador();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          content: Text("Hemos enviado una nueva clave de confirmación a ${widget.correo}."),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(
            auth.errorMessage ?? "No fue posible enviar la clave al correo. Intenta nuevamente.",
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isDark = AppColors.isDark(context);
    final accent = AppColors.accentOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);
    final textMuted = AppColors.textMutedOf(context);
    final borderColor = AppColors.borderOf(context);
    final tieneTicket = auth.ticketTemporal2fa != null && auth.metodo2fa == 'EMAIL';
    final cargando = auth.isLoading || _verificando;

    String? terminacionCuenta;
    final numCuenta = widget.numeroCuenta?.trim() ?? '';
    if (numCuenta.length >= 4) {
      terminacionCuenta = numCuenta.substring(numCuenta.length - 4);
    } else if (widget.clabe != null && widget.clabe!.trim().length >= 4) {
      final clabe = widget.clabe!.trim();
      terminacionCuenta = clabe.substring(clabe.length - 4);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Confirmar Cuenta"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: cargando ? null : () => Navigator.of(context).pop(false),
        ),
        actions: const [ThemeToggleButton()],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: GlassCard(
                borderRadius: 26,
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.verified_user_outlined, color: accent, size: 46),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      "Confirmar Cuenta Bancaria",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Hola ${widget.nombre}, para activar tu nueva cuenta bancaria, ingresa la clave de seguridad de 6 dígitos que enviamos a ${widget.correo}.",
                      style: TextStyle(fontSize: 14, color: textSecondary, height: 1.4),
                      textAlign: TextAlign.center,
                    ),
                    if (terminacionCuenta != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariantOf(context),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: borderColor),
                        ),
                        child: Text(
                          "Cuenta en proceso de activación: ****$terminacionCuenta",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: accent,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),

                    if (tieneTicket)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.info.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.info.withValues(alpha: 0.30)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.mark_email_unread_outlined, color: AppColors.info, size: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                "Hemos enviado un correo a ${widget.correo} con tu clave de confirmación de 6 dígitos. Revisa tu bandeja de entrada o spam.",
                                style: TextStyle(fontSize: 12, color: textPrimary, height: 1.35),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.warning.withValues(alpha: 0.40)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.info_outline, color: AppColors.warning, size: 22),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    "No pudimos confirmar el envío inicial de la clave. Solicita un nuevo envío a ${widget.correo}.",
                                    style: TextStyle(fontSize: 12, color: textPrimary, height: 1.35),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: cargando ? null : () => _reenviarClave(ignorarEspera: true),
                              icon: const Icon(Icons.send_rounded, size: 18),
                              label: const Text("Enviar clave al correo"),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 20),

                    // Cajas de entrada de 6 dígitos en estilo cristal
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(6, (index) {
                        return SizedBox(
                          width: 46,
                          height: 56,
                          child: TextField(
                            controller: _controllers[index],
                            focusNode: _focusNodes[index],
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            textAlign: TextAlign.center,
                            maxLength: 1,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: textPrimary,
                            ),
                            decoration: InputDecoration(
                              counterText: "",
                              contentPadding: EdgeInsets.zero,
                              filled: true,
                              fillColor: AppColors.surfaceVariantOf(context),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: borderColor, width: 1.4),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: accent, width: 2),
                              ),
                            ),
                            onChanged: (value) {
                              if (value.isNotEmpty && index < 5) {
                                _focusNodes[index + 1].requestFocus();
                              } else if (value.isEmpty && index > 0) {
                                _focusNodes[index - 1].requestFocus();
                              }
                              if (_codigoIngresado.length == 6) {
                                _confirmarCuenta();
                              }
                            },
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 12),

                    TextButton.icon(
                      onPressed: cargando ? null : _pegarDesdePortapapeles,
                      icon: const Icon(Icons.content_paste_go_rounded, size: 18),
                      label: const Text("Pegar clave desde portapapeles"),
                    ),
                    const SizedBox(height: 8),

                    Text(
                      "Clave válida por: ${_segundosRestantes ~/ 60}:${(_segundosRestantes % 60).toString().padLeft(2, '0')}",
                      style: TextStyle(
                        fontSize: 13,
                        color: textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 22),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: cargando ? null : _confirmarCuenta,
                        child: cargando
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: isDark ? const Color(0xFF04111F) : Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text("Confirmar y Activar Cuenta"),
                      ),
                    ),
                    const SizedBox(height: 14),

                    TextButton(
                      onPressed: _segundosReenvio <= 0 && !cargando ? _reenviarClave : null,
                      child: Text(
                        _segundosReenvio <= 0
                            ? "Reenviar clave al correo"
                            : "Reenviar clave disponible en ${_segundosReenvio}s",
                        style: TextStyle(
                          color: _segundosReenvio <= 0 ? accent : textMuted,
                          fontWeight: FontWeight.w600,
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
