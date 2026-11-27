import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/glass_widgets.dart';
import '../../providers/auth_provider.dart';
import 'session_conflict_dialog.dart';

class TwoFactorScreen extends StatefulWidget {
  const TwoFactorScreen({super.key});

  @override
  State<TwoFactorScreen> createState() => _TwoFactorScreenState();
}

class _TwoFactorScreenState extends State<TwoFactorScreen> {
  final List<TextEditingController> _controllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  int _segundosRestantes = 300; // 5 minutos de vigencia del código
  int _segundosReenvio = 30; // 30 segundos de espera entre reenvíos
  Timer? _timer;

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
    for (var c in _controllers) {
      c.dispose();
    }
    for (var f in _focusNodes) {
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
          content: Text("No se encontró un código de 6 dígitos en el portapapeles."),
        ),
      );
      return;
    }
    _aplicarCodigo(digitos);
    _verificarCodigo();
  }

  void _verificarCodigo({bool forzarCierre = false}) async {
    final codigo = _codigoIngresado;
    if (codigo.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Ingresa los 6 dígitos del código de seguridad.")),
      );
      return;
    }

    final authProvider = context.read<AuthProvider>();

    // Si hay sesión activa previa y no se ha forzado el cierre, mostrar diálogo modal
    if (authProvider.sesionActivaPrevia && !forzarCierre) {
      showDialog(
        context: context,
        builder: (_) => SessionConflictDialog(
          plataformaPrevia: authProvider.plataformaPrevia ?? "otra plataforma",
          onConfirmarForzarCierre: () => _verificarCodigo(forzarCierre: true),
        ),
      );
      return;
    }

    final exito = await authProvider.verificar2fa(codigo, forzarCierre: forzarCierre);
    if (!mounted) return;

    if (exito) {
      Navigator.of(context).pushNamedAndRemoveUntil('/dashboard', (route) => false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(authProvider.errorMessage ?? "Código incorrecto."),
        ),
      );
    }
  }

  Future<void> _reenviarCodigo() async {
    final auth = context.read<AuthProvider>();
    final ok = await auth.reenviar2fa();
    if (!mounted) return;
    if (ok) {
      _iniciarTemporizador();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          content: Text(
            "Hemos enviado un nuevo código de verificación a ${auth.correoUsuario ?? 'tu correo'}.",
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.danger,
          content: Text("No fue posible reenviar el código. Intenta nuevamente."),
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

    return Scaffold(
      appBar: AppBar(
        title: const Text("Verificación 2FA"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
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
                      child: Icon(Icons.mark_email_read_outlined, color: accent, size: 46),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      "Autenticación de Doble Factor",
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textPrimary),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Ingresa el código temporal de 6 dígitos generado por el servidor para tu cuenta ${auth.correoUsuario ?? ''}.",
                      style: TextStyle(fontSize: 14, color: textSecondary, height: 1.4),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),

                    // Aviso informativo de envío de código al correo electrónico
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.info.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.info.withValues(alpha: 0.30)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.email_outlined, color: AppColors.info, size: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "Hemos enviado un código de verificación de 6 dígitos a ${auth.correoUsuario ?? 'tu correo electrónico'}. Revisa tu bandeja de entrada o carpeta de spam.",
                              style: TextStyle(fontSize: 12, color: textPrimary, height: 1.35),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Alerta de sesión activa previa
                    if (auth.sesionActivaPrevia) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.warning.withValues(alpha: 0.40)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.devices, color: AppColors.warning, size: 22),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                "Tienes una sesión activa en ${auth.plataformaPrevia}. Al verificar, dicha sesión se cerrará.",
                                style: TextStyle(fontSize: 12, color: textPrimary),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],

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
                                _verificarCodigo();
                              }
                            },
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 12),

                    // Botón para pegar código desde el portapapeles
                    TextButton.icon(
                      onPressed: _pegarDesdePortapapeles,
                      icon: const Icon(Icons.content_paste_go_rounded, size: 18),
                      label: const Text("Pegar código desde portapapeles"),
                    ),
                    const SizedBox(height: 8),

                    // Temporizador de vigencia
                    Text(
                      "Código válido por: ${_segundosRestantes ~/ 60}:${(_segundosRestantes % 60).toString().padLeft(2, '0')}",
                      style: TextStyle(fontSize: 13, color: textSecondary, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 22),

                    // Botón de Verificación
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: auth.isLoading ? null : () => _verificarCodigo(),
                        child: auth.isLoading
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: isDark ? const Color(0xFF04111F) : Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text("Confirmar y Entrar"),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Reenviar código con enfriamiento de 30s
                    TextButton(
                      onPressed: _segundosReenvio <= 0 && !auth.isLoading ? _reenviarCodigo : null,
                      child: Text(
                        _segundosReenvio <= 0
                            ? "Reenviar nuevo código al correo"
                            : "Reenviar código disponible en ${_segundosReenvio}s",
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
