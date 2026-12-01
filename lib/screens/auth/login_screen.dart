import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/api_constants.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/input_security_validator.dart';
import '../../core/widgets/glass_widgets.dart';
import '../../providers/auth_provider.dart';
import '../../services/biometric_service.dart';
import '../../services/storage_service.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';
import 'two_factor_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _correoController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocusNode = FocusNode();
  bool _obscurePassword = true;
  int _intentosFallidosLocales = 0;
  int _segundosEsperaLocal = 0;
  Timer? _cooldownTimer;
  bool _biometriaLista = false;
  String? _correoBiometrico;
  String _etiquetaBiometria = "Rostro / Biometría";
  bool _autenticandoBiometria = false;
  bool _sesionGuardadaLista = false;
  String _metodo2faSeleccionado = 'TOTP';

  @override
  void initState() {
    super.initState();
    _cargarEstadoBiometria();
  }

  Future<void> _cargarEstadoBiometria() async {
    final metodoGuardado = await StorageService.obtenerMetodo2faPreferido();
    if (kIsWeb) {
      if (mounted) {
        setState(() => _metodo2faSeleccionado = metodoGuardado);
      }
      return;
    }
    final disponible = await BiometricService.estaDisponibleEnDispositivo();
    final activa = await StorageService.esBiometriaHabilitada();
    final creds = activa ? await StorageService.obtenerCredencialesBiometricas() : null;
    final token = await StorageService.obtenerToken();
    final correoToken = await StorageService.obtenerCorreo();
    final etiqueta = disponible
        ? await BiometricService.obtenerEtiquetaBiometria()
        : "Rostro / Biometría";

    if (!mounted) return;
    setState(() {
      _metodo2faSeleccionado = metodoGuardado;
      _biometriaLista = disponible && activa && creds != null;
      _correoBiometrico = creds?.correo;
      _etiquetaBiometria = etiqueta;
      _sesionGuardadaLista = token != null &&
          token.isNotEmpty &&
          creds != null &&
          (correoToken ?? '').trim().toLowerCase() == creds.correo.toLowerCase();
      if (_biometriaLista && _correoController.text.trim().isEmpty && creds != null) {
        _correoController.text = creds.correo;
      }
    });
  }

  Future<void> _ingresarConBiometria() async {
    if (_autenticandoBiometria || _segundosEsperaLocal > 0) return;
    setState(() => _autenticandoBiometria = true);

    final bio = await BiometricService.autenticar(
      motivo: "Usa tu $_etiquetaBiometria para ingresar a Banca Digital",
    );
    if (!mounted) return;

    if (!bio.autenticado) {
      setState(() => _autenticandoBiometria = false);
      if (bio.mensajeError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.danger,
            content: Text(bio.mensajeError!),
          ),
        );
      }
      return;
    }

    final auth = context.read<AuthProvider>();
    if (_sesionGuardadaLista &&
        auth.isAuthenticated &&
        (auth.correoUsuario ?? '').trim().toLowerCase() ==
            (_correoBiometrico ?? '').trim().toLowerCase()) {
      setState(() => _autenticandoBiometria = false);
      Navigator.of(context).pushReplacementNamed(auth.esAdmin ? '/admin' : '/dashboard');
      return;
    }

    final creds = await StorageService.obtenerCredencialesBiometricas();
    if (!mounted) return;
    if (creds == null) {
      setState(() {
        _autenticandoBiometria = false;
        _biometriaLista = false;
      });
      return;
    }

    _correoController.text = creds.correo;
    final exito = await auth.iniciarSesion(
      creds.correo,
      creds.password,
      plataforma: ApiConstants.plataformaDetectada,
      metodo2fa: _metodo2faSeleccionado,
    );
    if (!mounted) return;
    setState(() => _autenticandoBiometria = false);

    if (exito) {
      _intentosFallidosLocales = 0;
      if (auth.requiere2fa) {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const TwoFactorScreen()),
        );
      } else {
        Navigator.of(context).pushReplacementNamed(auth.esAdmin ? '/admin' : '/dashboard');
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(auth.errorMessage ?? "Error al iniciar sesión con $_etiquetaBiometria."),
        ),
      );
    }
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _correoController.dispose();
    _passwordController.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  void _activarEnfriamientoProgresivo(int segundos) {
    _cooldownTimer?.cancel();
    setState(() => _segundosEsperaLocal = segundos);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_segundosEsperaLocal <= 1) {
        t.cancel();
        setState(() => _segundosEsperaLocal = 0);
      } else {
        setState(() => _segundosEsperaLocal--);
      }
    });
  }

  void _submit() async {
    if (_segundosEsperaLocal > 0) return;
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final correoLimpio = InputSecurityValidator.limpiar(_correoController.text).toLowerCase();
    final exito = await auth.iniciarSesion(
      correoLimpio,
      _passwordController.text,
      plataforma: ApiConstants.plataformaDetectada,
      metodo2fa: _metodo2faSeleccionado,
    );

    if (!mounted) return;

    if (exito) {
      _intentosFallidosLocales = 0;
      if (auth.requiere2fa) {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const TwoFactorScreen()),
        );
      } else {
        Navigator.of(context).pushReplacementNamed('/dashboard');
      }
    } else {
      _intentosFallidosLocales++;
      if (_intentosFallidosLocales >= 3) {
        _activarEnfriamientoProgresivo(15);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(auth.errorMessage ?? "Error al iniciar sesión."),
        ),
      );
    }
  }

  Future<void> _irARegistro() async {
    final correoRegistrado = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );

    if (!mounted) return;
    if (correoRegistrado != null && correoRegistrado.isNotEmpty) {
      setState(() {
        _correoController.text = correoRegistrado;
        _passwordController.clear();
      });
      _passwordFocusNode.requestFocus();
    }
  }

  Future<void> _irARecuperarPassword() async {
    final correoActualizado = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ForgotPasswordScreen(correoInicial: _correoController.text.trim()),
      ),
    );

    if (!mounted) return;
    if (correoActualizado != null && correoActualizado.isNotEmpty) {
      setState(() {
        _correoController.text = correoActualizado;
        _passwordController.clear();
      });
      _passwordFocusNode.requestFocus();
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
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: 8,
              right: 12,
              child: ThemeToggleButton(iconColor: textSecondary),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 28.0),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: GlassCard(
                    borderRadius: 26,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                    child: Form(
                      key: _formKey,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Header con Isotipo Bancario Glass
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: isDark
                                      ? [AppColors.darkAccent, const Color(0xFF0066FF)]
                                      : [AppColors.primary, AppColors.accent],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: accent.withValues(alpha: 0.30),
                                    blurRadius: 18,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: const Icon(Icons.account_balance_rounded, size: 42, color: Colors.white),
                            ),
                          ),
                          const SizedBox(height: 22),
                          Text(
                            "Banca Digital",
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: textPrimary,
                              letterSpacing: -0.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            "Ecosistema de Comercio & Pagos de Servicios",
                            style: TextStyle(fontSize: 14, color: textSecondary),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),

                          // Campo de Correo Electrónico
                          TextFormField(
                            controller: _correoController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autocorrect: false,
                            enableSuggestions: false,
                            inputFormatters: InputSecurityValidator.emailFormatters,
                            decoration: const InputDecoration(
                              labelText: "Correo Electrónico",
                              hintText: "ejemplo@correo.com",
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                            validator: InputSecurityValidator.validarCorreoSeguro,
                          ),
                          const SizedBox(height: 16),

                          // Campo de Contraseña
                          TextFormField(
                            controller: _passwordController,
                            focusNode: _passwordFocusNode,
                            obscureText: _obscurePassword,
                            autocorrect: false,
                            enableSuggestions: false,
                            maxLength: 72,
                            inputFormatters: [
                              FilteringTextInputFormatter.deny(RegExp(r'[\x00-\x1F\x7F]')),
                            ],
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) =>
                                (auth.isLoading || _segundosEsperaLocal > 0) ? null : _submit(),
                            decoration: InputDecoration(
                              labelText: "Contraseña",
                              hintText: "Ingresa tu contraseña bancaria",
                              counterText: "",
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                              ),
                            ),
                            validator: (val) {
                              if (val == null || val.isEmpty) return "La contraseña es obligatoria";
                              if (val.length > 72) return "La contraseña excede la longitud permitida";
                              return null;
                            },
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: auth.isLoading ? null : _irARecuperarPassword,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                "¿Olvidaste tu contraseña?",
                                style: TextStyle(
                                  fontSize: 13,
                                  color: accent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            "Segundo paso de verificación",
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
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
                            selected: {_metodo2faSeleccionado},
                            onSelectionChanged: (auth.isLoading || _autenticandoBiometria)
                                ? null
                                : (sel) {
                                    final elegido = sel.first;
                                    setState(() => _metodo2faSeleccionado = elegido);
                                    StorageService.guardarMetodo2faPreferido(elegido);
                                  },
                          ),
                          const SizedBox(height: 18),

                          // Botón de Inicio
                          ElevatedButton(
                            onPressed: (auth.isLoading || _segundosEsperaLocal > 0) ? null : _submit,
                            child: auth.isLoading
                                ? SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      color: isDark ? const Color(0xFF04111F) : Colors.white,
                                      strokeWidth: 2.2,
                                    ),
                                  )
                                : Text(
                                    _segundosEsperaLocal > 0
                                        ? "Espera ${_segundosEsperaLocal}s por seguridad..."
                                        : "Iniciar Sesión",
                                  ),
                          ),
                          if (!kIsWeb && _biometriaLista) ...[
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: (auth.isLoading ||
                                      _autenticandoBiometria ||
                                      _segundosEsperaLocal > 0)
                                  ? null
                                  : _ingresarConBiometria,
                              icon: const Icon(Icons.face_rounded),
                              label: Text(
                                _autenticandoBiometria
                                    ? "Verificando $_etiquetaBiometria..."
                                    : "Ingresar con $_etiquetaBiometria",
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),

                          // Separador y Creación de Cuenta Nueva
                          Row(
                            children: [
                              Expanded(child: Divider(color: borderColor)),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  "¿Eres nuevo aquí?",
                                  style: TextStyle(fontSize: 12, color: textSecondary),
                                ),
                              ),
                              Expanded(child: Divider(color: borderColor)),
                            ],
                          ),
                          const SizedBox(height: 14),

                          OutlinedButton.icon(
                            onPressed: auth.isLoading ? null : _irARegistro,
                            icon: const Icon(Icons.person_add_alt_1_rounded),
                            label: const Text("Crear Cuenta Bancaria Nueva"),
                          ),
                          const SizedBox(height: 20),

                          // Pie informativo
                          Center(
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Icon(Icons.lock, size: 14, color: textMuted),
                                const SizedBox(width: 6),
                                Text(
                                  "Conexión Cifrada con GestoPago Core API",
                                  style: TextStyle(fontSize: 12, color: textMuted),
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
          ],
        ),
      ),
    );
  }
}
