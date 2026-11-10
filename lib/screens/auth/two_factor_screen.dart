import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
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

  int _segundosRestantes = 300; // 5 minutos
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _iniciarTemporizador();
  }

  void _iniciarTemporizador() {
    _timer?.cancel();
    setState(() => _segundosRestantes = 300);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_segundosRestantes > 0) {
        setState(() => _segundosRestantes--);
      } else {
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
      Navigator.of(context).pushReplacementNamed('/dashboard');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(authProvider.errorMessage ?? "Código incorrecto."),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Verificación 2FA"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.shield_outlined, color: AppColors.accent, size: 48),
              ),
              const SizedBox(height: 20),
              const Text(
                "Autenticación de Doble Factor",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                "Ingresa el código temporal de 6 dígitos generado por el servidor para tu cuenta ${auth.correoUsuario ?? ''}.",
                style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.4),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // Banner con código sugerido/simulado para pruebas y evaluación del docente
              if (auth.codigoOtpHint != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.success.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.key, color: AppColors.success, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        "Código OTP: ${auth.codigoOtpHint}",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                          letterSpacing: 2.0,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.paste_rounded, size: 18),
                        tooltip: "Pegar código",
                        onPressed: () {
                          final digits = auth.codigoOtpHint!.split('');
                          for (int i = 0; i < 6 && i < digits.length; i++) {
                            _controllers[i].text = digits[i];
                          }
                          setState(() {});
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Alerta de sesión activa previa
              if (auth.sesionActivaPrevia) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.devices, color: AppColors.warning, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "Tienes una sesión activa en ${auth.plataformaPrevia}. Al verificar, dicha sesión se cerrará.",
                          style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Cajas de entrada de 6 dígitos
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (index) {
                  return SizedBox(
                    width: 48,
                    height: 56,
                    child: TextField(
                      controller: _controllers[index],
                      focusNode: _focusNodes[index],
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 1,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      decoration: InputDecoration(
                        counterText: "",
                        contentPadding: EdgeInsets.zero,
                        filled: true,
                        fillColor: Colors.white,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppColors.border, width: 1.5),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppColors.accent, width: 2),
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
              const SizedBox(height: 24),

              // Temporizador
              Text(
                "Expira en: ${_segundosRestantes ~/ 60}:${(_segundosRestantes % 60).toString().padLeft(2, '0')}",
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 30),

              // Botón de Verificación
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: auth.isLoading ? null : () => _verificarCodigo(),
                  child: auth.isLoading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text("Confirmar y Entrar"),
                ),
              ),
              const SizedBox(height: 16),

              // Reenviar código
              TextButton(
                onPressed: _segundosRestantes <= 0 ? () async {
                  await auth.reenviar2fa();
                  _iniciarTemporizador();
                } : null,
                child: Text(
                  _segundosRestantes <= 0 ? "Reenviar nuevo código" : "Espera para solicitar nuevo código",
                  style: TextStyle(
                    color: _segundosRestantes <= 0 ? AppColors.accent : AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
