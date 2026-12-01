import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/glass_widgets.dart';
import '../../providers/auth_provider.dart';
import '../../services/storage_service.dart';
import 'session_conflict_dialog.dart';

class TwoFactorScreen extends StatefulWidget {
  const TwoFactorScreen({super.key});

  @override
  State<TwoFactorScreen> createState() => _TwoFactorScreenState();
}

class _TwoFactorScreenState extends State<TwoFactorScreen> {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  int _segundosRestantesTicket = 300; // 5 min de vigencia del ticket temporal
  int _segundosRestantesTotp = 30 - (DateTime.now().second % 30);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _iniciarTemporizador();
  }

  void _iniciarTemporizador() {
    _timer?.cancel();
    setState(() {
      _segundosRestantesTicket = 300;
      _segundosRestantesTotp = 30 - (DateTime.now().second % 30);
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        if (_segundosRestantesTicket > 0) {
          _segundosRestantesTicket--;
        }
        _segundosRestantesTotp = 30 - (DateTime.now().second % 30);
      });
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
          content: Text(
            "No se encontró un código de 6 dígitos en el portapapeles.",
          ),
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
        const SnackBar(
          content: Text("Ingresa los 6 dígitos de tu app de autenticación."),
        ),
      );
      return;
    }

    final authProvider = context.read<AuthProvider>();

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

    final exito = await authProvider.verificar2fa(
      codigo,
      forzarCierre: forzarCierre,
    );
    if (!mounted) return;

    if (exito) {
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/dashboard', (route) => false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(
            authProvider.errorMessage ?? "Código incorrecto o expirado.",
          ),
        ),
      );
    }
  }

  Future<void> _renovarTicket({String? metodoOverride}) async {
    final auth = context.read<AuthProvider>();
    final metodo = metodoOverride ?? (auth.metodo2fa == 'EMAIL' ? 'EMAIL' : 'TOTP');
    final ok = await auth.reenviar2fa(metodo2fa: metodo);
    if (!mounted) return;
    if (ok) {
      for (final c in _controllers) {
        c.clear();
      }
      await StorageService.guardarMetodo2faPreferido(metodo);
      if (!mounted) return;
      _iniciarTemporizador();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          content: Text(
            metodo == 'EMAIL'
                ? "Enviamos un código de 6 dígitos a tu correo electrónico."
                : "Sesión de verificación renovada por 5 minutos.",
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(
            auth.errorMessage ??
                "No fue posible renovar la verificación. Inicia sesión nuevamente.",
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final esEmail = auth.metodo2fa == 'EMAIL';
    final esSetup = !esEmail &&
        auth.requiereConfigurarTotp &&
        auth.totpOtpAuthUri != null &&
        auth.totpOtpAuthUri!.isNotEmpty;
    final metodoActualSegment = esEmail ? 'EMAIL' : 'TOTP';
    final isDark = AppColors.isDark(context);
    final accent = AppColors.accentOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);
    final textMuted = AppColors.textMutedOf(context);
    final borderColor = AppColors.borderOf(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          esEmail
              ? "Verificación por Correo"
              : esSetup
                  ? "Vincular Autenticador"
                  : "Verificación 2FA",
        ),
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
              constraints: const BoxConstraints(maxWidth: 480),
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
                      child: Icon(
                        esEmail
                            ? Icons.mark_email_read_rounded
                            : esSetup
                                ? Icons.qr_code_2_rounded
                                : Icons.phonelink_lock_rounded,
                        color: accent,
                        size: 46,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      esEmail
                          ? "Código por Correo Electrónico"
                          : esSetup
                              ? "Vincula tu App de Autenticación"
                              : "App de Autenticación",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      esEmail
                          ? "Ingresa el código de 6 dígitos que enviamos a ${auth.correoUsuario ?? 'tu correo electrónico'}."
                          : esSetup
                              ? "Escanea el QR con Google Authenticator, Microsoft Authenticator o Authy para ${auth.correoUsuario ?? 'tu cuenta'}, e ingresa el código de 6 dígitos."
                              : "Abre tu app de autenticación e ingresa el código de 6 dígitos vigente para ${auth.correoUsuario ?? 'tu cuenta'}.",
                      style: TextStyle(
                        fontSize: 13.5,
                        color: textSecondary,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment<String>(
                            value: 'TOTP',
                            icon: Icon(Icons.phonelink_lock_rounded, size: 17),
                            label: Text("App Autenticadora"),
                          ),
                          ButtonSegment<String>(
                            value: 'EMAIL',
                            icon: Icon(Icons.mark_email_read_outlined, size: 17),
                            label: Text("Código por Correo"),
                          ),
                        ],
                        selected: {metodoActualSegment},
                        onSelectionChanged: auth.isLoading
                            ? null
                            : (sel) {
                                final nuevo = sel.first;
                                if (nuevo != metodoActualSegment) {
                                  _renovarTicket(metodoOverride: nuevo);
                                }
                              },
                      ),
                    ),
                    const SizedBox(height: 18),

                    if (esEmail) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.info.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.info.withValues(alpha: 0.30),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              color: AppColors.info,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                "Revisa tu bandeja de entrada o carpeta de spam. El código vence en 5 minutos.",
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: textPrimary,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ] else if (esSetup) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: QrImageView(
                          data: auth.totpOtpAuthUri!,
                          version: QrVersions.auto,
                          size: 185,
                          backgroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (auth.totpSecretoManual != null &&
                          auth.totpSecretoManual!.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariantOf(context),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: borderColor),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Clave de configuración manual",
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    SelectableText(
                                      auth.totpSecretoManual!,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: textPrimary,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: "Copiar clave secreta",
                                icon: Icon(Icons.copy_rounded, color: accent),
                                onPressed: () {
                                  final limpia = auth.totpSecretoManual!
                                      .replaceAll(' ', '');
                                  Clipboard.setData(
                                    ClipboardData(text: limpia),
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        "Clave copiada al portapapeles.",
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 16),
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.info.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.info.withValues(alpha: 0.30),
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.timer_outlined,
                                  color: AppColors.info,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    "Nuevo código en ${_segundosRestantesTotp}s",
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: _segundosRestantesTotp / 30.0,
                                minHeight: 5,
                                color: accent,
                                backgroundColor:
                                    AppColors.info.withValues(alpha: 0.18),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],

                    if (auth.sesionActivaPrevia) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.warning.withValues(alpha: 0.40),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.devices,
                              color: AppColors.warning,
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                "Tienes una sesión activa en ${auth.plataformaPrevia}. Al verificar, dicha sesión se cerrará.",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Cajas de entrada de 6 dígitos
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
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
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
                                borderSide: BorderSide(
                                  color: borderColor,
                                  width: 1.4,
                                ),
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

                    TextButton.icon(
                      onPressed: _pegarDesdePortapapeles,
                      icon: const Icon(Icons.content_paste_go_rounded, size: 18),
                      label: const Text("Pegar código desde portapapeles"),
                    ),
                    const SizedBox(height: 6),

                    Text(
                      "Sesión de verificación válida por: ${_segundosRestantesTicket ~/ 60}:${(_segundosRestantesTicket % 60).toString().padLeft(2, '0')}",
                      style: TextStyle(
                        fontSize: 12.5,
                        color: textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 18),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: auth.isLoading ? null : () => _verificarCodigo(),
                        child: auth.isLoading
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: isDark
                                      ? const Color(0xFF04111F)
                                      : Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                esSetup
                                    ? "Vincular y Entrar"
                                    : "Confirmar y Entrar",
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    TextButton(
                      onPressed: auth.isLoading ? null : () => _renovarTicket(),
                      child: Text(
                        esEmail
                            ? "Reenviar código al correo"
                            : "Renovar tiempo de verificación",
                        style: TextStyle(
                          color: _segundosRestantesTicket < 60
                              ? accent
                              : textMuted,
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
