import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/curp_rfc_validator.dart';
import '../../core/utils/input_security_validator.dart';
import '../../core/widgets/glass_widgets.dart';
import '../../providers/auth_provider.dart';

/// Pantalla de recuperación de contraseña en 2 pasos mediante código OTP enviado al correo.
class ForgotPasswordScreen extends StatefulWidget {
  final String? correoInicial;

  const ForgotPasswordScreen({super.key, this.correoInicial});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _correoFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();

  late final TextEditingController _correoCtrl;
  final List<TextEditingController> _otpControllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _otpFocusNodes = List.generate(6, (_) => FocusNode());
  final _passwordCtrl = TextEditingController();
  final _confirmarPasswordCtrl = TextEditingController();

  bool _codigoEnviado = false;
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  int _segundosRestantes = 300;
  int _segundosReenvio = 30;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _correoCtrl = TextEditingController(text: widget.correoInicial ?? '');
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
    _correoCtrl.dispose();
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _otpFocusNodes) {
      f.dispose();
    }
    _passwordCtrl.dispose();
    _confirmarPasswordCtrl.dispose();
    super.dispose();
  }

  String get _codigoIngresado => _otpControllers.map((c) => c.text).join();

  void _aplicarCodigo(String texto) {
    final soloDigitos = texto.replaceAll(RegExp(r'\D'), '');
    if (soloDigitos.isEmpty) return;

    for (int i = 0; i < 6 && i < soloDigitos.length; i++) {
      _otpControllers[i].text = soloDigitos[i];
    }
    setState(() {});
    if (soloDigitos.length >= 6) {
      _otpFocusNodes[5].requestFocus();
    }
  }

  Future<void> _pegarDesdePortapapeles() async {
    final data = await Clipboard.getData('text/plain');
    final digitos = (data?.text ?? '').replaceAll(RegExp(r'\D'), '');
    if (digitos.length < 6) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.warning,
          content: Text("No se encontró un código de 6 dígitos en el portapapeles."),
        ),
      );
      return;
    }
    _aplicarCodigo(digitos);
  }

  Future<void> _solicitarCodigo({bool esReenvio = false}) async {
    if (!esReenvio && !(_correoFormKey.currentState?.validate() ?? false)) return;

    final auth = context.read<AuthProvider>();
    final ok = await auth.solicitarCodigoRecuperacion(_correoCtrl.text.trim());
    if (!mounted) return;

    if (ok) {
      setState(() => _codigoEnviado = true);
      _iniciarTemporizador();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          content: Text(
            "Enviamos una clave de recuperación de 6 dígitos a ${_correoCtrl.text.trim()}.",
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(
            auth.errorMessage ?? "No fue posible enviar el código de recuperación.",
          ),
        ),
      );
    }
  }

  Future<void> _restablecerPassword() async {
    final codigo = _codigoIngresado;
    if (codigo.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.warning,
          content: Text("Ingresa los 6 dígitos enviados a tu correo."),
        ),
      );
      return;
    }
    if (!(_resetFormKey.currentState?.validate() ?? false)) return;

    final correo = _correoCtrl.text.trim().toLowerCase();
    final auth = context.read<AuthProvider>();
    final ok = await auth.restablecerPasswordConCodigo(
      correo: correo,
      codigoOtp: codigo,
      passwordNueva: _passwordCtrl.text,
    );

    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.success,
          content: Text("Contraseña restablecida correctamente. Ya puedes iniciar sesión."),
        ),
      );
      Navigator.of(context).pop(correo);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(auth.errorMessage ?? "No fue posible restablecer tu contraseña."),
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

    final passwordActual = _passwordCtrl.text;
    final faltantes = CurpRfcValidator.obtenerRequisitosPasswordFaltantes(passwordActual);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Recuperar Contraseña"),
        actions: const [ThemeToggleButton()],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: GlassCard(
                borderRadius: 26,
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _codigoEnviado ? Icons.password_rounded : Icons.lock_reset_rounded,
                          color: accent,
                          size: 44,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      _codigoEnviado ? "Verifica tu Correo y Crea tu Clave" : "¿Olvidaste tu Contraseña?",
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _codigoEnviado
                          ? "Ingresa el código de 6 dígitos que enviamos a ${_correoCtrl.text.trim()} y define tu nueva contraseña bancaria."
                          : "Ingresa el correo electrónico de tu cuenta bancaria para enviarte una clave de verificación de 6 dígitos.",
                      style: TextStyle(fontSize: 13.5, color: textSecondary, height: 1.4),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 22),

                    if (!_codigoEnviado)
                      Form(
                        key: _correoFormKey,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _correoCtrl,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.done,
                              autocorrect: false,
                              enableSuggestions: false,
                              inputFormatters: InputSecurityValidator.emailFormatters,
                              onFieldSubmitted: (_) => auth.isLoading ? null : _solicitarCodigo(),
                              decoration: const InputDecoration(
                                labelText: "Correo Electrónico",
                                hintText: "ejemplo@correo.com",
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                              validator: InputSecurityValidator.validarCorreoSeguro,
                            ),
                            const SizedBox(height: 22),
                            ElevatedButton(
                              onPressed: auth.isLoading ? null : () => _solicitarCodigo(),
                              child: auth.isLoading
                                  ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        color: isDark ? const Color(0xFF04111F) : Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text("Enviar Código de Recuperación"),
                            ),
                          ],
                        ),
                      )
                    else
                      Form(
                        key: _resetFormKey,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.info.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.info.withValues(alpha: 0.30)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.mark_email_read_outlined, color: AppColors.info, size: 20),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      "Código enviado a ${_correoCtrl.text.trim()}. Vigente por ${_segundosRestantes ~/ 60}:${(_segundosRestantes % 60).toString().padLeft(2, '0')}.",
                                      style: TextStyle(fontSize: 12, color: textPrimary, height: 1.35),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: List.generate(6, (index) {
                                return SizedBox(
                                  width: 44,
                                  height: 54,
                                  child: TextField(
                                    controller: _otpControllers[index],
                                    focusNode: _otpFocusNodes[index],
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                    textAlign: TextAlign.center,
                                    maxLength: 1,
                                    style: TextStyle(
                                      fontSize: 20,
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
                                        _otpFocusNodes[index + 1].requestFocus();
                                      } else if (value.isEmpty && index > 0) {
                                        _otpFocusNodes[index - 1].requestFocus();
                                      }
                                    },
                                  ),
                                );
                              }),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                TextButton.icon(
                                  onPressed: auth.isLoading ? null : _pegarDesdePortapapeles,
                                  icon: const Icon(Icons.content_paste_go_rounded, size: 17),
                                  label: const Text("Pegar código", style: TextStyle(fontSize: 12.5)),
                                ),
                                TextButton(
                                  onPressed: _segundosReenvio <= 0 && !auth.isLoading
                                      ? () => _solicitarCodigo(esReenvio: true)
                                      : null,
                                  child: Text(
                                    _segundosReenvio <= 0
                                        ? "Reenviar código"
                                        : "Reenviar en ${_segundosReenvio}s",
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: _segundosReenvio <= 0 ? accent : textMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            TextFormField(
                              controller: _passwordCtrl,
                              obscureText: _obscurePass,
                              maxLength: 12,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                labelText: "Nueva Contraseña Bancaria * (8 a 12 caracteres)",
                                counterText: "",
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  icon: Icon(_obscurePass ? Icons.visibility_off : Icons.visibility),
                                  onPressed: () => setState(() => _obscurePass = !_obscurePass),
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) return "La nueva contraseña es obligatoria";
                                final falt = CurpRfcValidator.obtenerRequisitosPasswordFaltantes(v);
                                if (falt.isNotEmpty) {
                                  return "Falta: ${falt.join(', ')}";
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 10),
                            _RequisitosPasswordResumen(
                              password: passwordActual,
                              faltantes: faltantes,
                            ),
                            const SizedBox(height: 14),

                            TextFormField(
                              controller: _confirmarPasswordCtrl,
                              obscureText: _obscureConfirm,
                              maxLength: 12,
                              decoration: InputDecoration(
                                labelText: "Confirmar Nueva Contraseña *",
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
                            const SizedBox(height: 22),

                            ElevatedButton(
                              onPressed: auth.isLoading ? null : _restablecerPassword,
                              child: auth.isLoading
                                  ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        color: isDark ? const Color(0xFF04111F) : Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text("Restablecer Contraseña"),
                            ),
                            const SizedBox(height: 10),
                            TextButton(
                              onPressed: auth.isLoading
                                  ? null
                                  : () {
                                      _timer?.cancel();
                                      setState(() => _codigoEnviado = false);
                                    },
                              child: Text(
                                "Cambiar correo electrónico",
                                style: TextStyle(color: textSecondary),
                              ),
                            ),
                          ],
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

class _RequisitosPasswordResumen extends StatelessWidget {
  final String password;
  final List<String> faltantes;

  const _RequisitosPasswordResumen({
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
      ("Un carácter especial", RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=/\\\[\];~`]').hasMatch(password)),
    ];

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariantOf(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: faltantes.isEmpty && password.isNotEmpty
              ? AppColors.success.withValues(alpha: 0.45)
              : AppColors.borderOf(context),
        ),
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
