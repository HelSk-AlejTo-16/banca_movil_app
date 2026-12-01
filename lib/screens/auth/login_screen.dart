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
import 'landing_home_section.dart';
import 'register_screen.dart';
import 'two_factor_screen.dart';

enum _LoginSection { inicio, acceso, servicios, seguridad, soporte }

class LoginScreen extends StatefulWidget {
  final bool abrirDirectoEnLogin;

  const LoginScreen({super.key, this.abrirDirectoEnLogin = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _formKey = GlobalKey<FormState>();
  late _LoginSection _seccionActiva;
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

  @override
  void initState() {
    super.initState();
    _seccionActiva =
        widget.abrirDirectoEnLogin ? _LoginSection.acceso : _LoginSection.inicio;
    _cargarEstadoBiometria();
  }

  Future<void> _cargarEstadoBiometria() async {
    if (kIsWeb) return;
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

  Widget _construirMenuLateral(BuildContext context, {required bool esDrawer}) {
    final isDark = AppColors.isDark(context);
    final accent = AppColors.accentOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);
    final textMuted = AppColors.textMutedOf(context);
    final borderColor = AppColors.borderOf(context);

    void seleccionarSeccion(_LoginSection seccion) {
      if (esDrawer) Navigator.of(context).pop();
      setState(() => _seccionActiva = seccion);
    }

    void ejecutarAccion(VoidCallback accion) {
      if (esDrawer) Navigator.of(context).pop();
      accion();
    }

    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF071525).withValues(alpha: 0.78)
            : Colors.white.withValues(alpha: 0.76),
        border: Border(
          right: BorderSide(color: borderColor, width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isDark
                              ? [AppColors.darkAccent, const Color(0xFF0066FF)]
                              : [AppColors.primary, AppColors.accent],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.account_balance_rounded,
                        size: 24,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Banca Digital",
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: textPrimary,
                            ),
                          ),
                          Text(
                            "Portal GestoPago",
                            style: TextStyle(
                              fontSize: 12,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.success.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.circle, size: 8, color: AppColors.success),
                      const SizedBox(width: 6),
                      Text(
                        "Plataforma en línea",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.incomeColorOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: borderColor),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Text(
                    "ACCESO",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.1,
                      color: textMuted,
                    ),
                  ),
                ),
                _MenuNavTile(
                  icon: Icons.home_rounded,
                  label: "Inicio",
                  selected: _seccionActiva == _LoginSection.inicio,
                  onTap: () => seleccionarSeccion(_LoginSection.inicio),
                ),
                _MenuNavTile(
                  icon: Icons.login_rounded,
                  label: "Iniciar Sesión",
                  selected: _seccionActiva == _LoginSection.acceso,
                  onTap: () => seleccionarSeccion(_LoginSection.acceso),
                ),
                _MenuNavTile(
                  icon: Icons.person_add_alt_1_rounded,
                  label: "Abrir Cuenta Nueva",
                  selected: false,
                  onTap: () => ejecutarAccion(_irARegistro),
                ),
                _MenuNavTile(
                  icon: Icons.lock_reset_rounded,
                  label: "Recuperar Acceso",
                  selected: false,
                  onTap: () => ejecutarAccion(_irARecuperarPassword),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Text(
                    "PLATAFORMA",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.1,
                      color: textMuted,
                    ),
                  ),
                ),
                _MenuNavTile(
                  icon: Icons.grid_view_rounded,
                  label: "Servicios y Recargas",
                  selected: _seccionActiva == _LoginSection.servicios,
                  onTap: () => seleccionarSeccion(_LoginSection.servicios),
                ),
                _MenuNavTile(
                  icon: Icons.verified_user_outlined,
                  label: "Seguridad Bancaria",
                  selected: _seccionActiva == _LoginSection.seguridad,
                  onTap: () => seleccionarSeccion(_LoginSection.seguridad),
                ),
                _MenuNavTile(
                  icon: Icons.support_agent_rounded,
                  label: "Ayuda y Soporte",
                  selected: _seccionActiva == _LoginSection.soporte,
                  onTap: () => seleccionarSeccion(_LoginSection.soporte),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: borderColor),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.lock_outline, size: 15, color: accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Conexión cifrada HTTPS",
                    style: TextStyle(fontSize: 11.5, color: textMuted),
                  ),
                ),
                ThemeToggleButton(iconColor: textSecondary),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirTarjetaSeccionInformativa(BuildContext context) {
    final accent = AppColors.accentOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);

    late final IconData icono;
    late final String titulo;
    late final String subtitulo;
    late final List<_InfoFeatureTile> elementos;

    switch (_seccionActiva) {
      case _LoginSection.servicios:
        icono = Icons.grid_view_rounded;
        titulo = "Servicios y Recargas GestoPago";
        subtitulo = "Opera tus pagos diarios desde una sola cuenta digital con acreditación en tiempo real.";
        elementos = const [
          _InfoFeatureTile(
            icon: Icons.receipt_long_rounded,
            title: "Pago de Servicios",
            subtitle: "Luz, agua, telefonía, internet, televisión y más con referencia validada.",
          ),
          _InfoFeatureTile(
            icon: Icons.smartphone_rounded,
            title: "Recargas Telefónicas",
            subtitle: "Tiempo aire y paquetes conectados directamente al catálogo de GestoPago.",
          ),
          _InfoFeatureTile(
            icon: Icons.mark_email_read_outlined,
            title: "Ticket Digital al Correo",
            subtitle: "Cada compra aprobada genera comprobante detallado en pantalla y en tu correo.",
          ),
          _InfoFeatureTile(
            icon: Icons.account_balance_wallet_outlined,
            title: "Cuenta y CLABE Propia",
            subtitle: "Administra saldo, depósitos, historial de movimientos y conciliación.",
          ),
        ];
        break;
      case _LoginSection.seguridad:
        icono = Icons.verified_user_rounded;
        titulo = "Seguridad Bancaria Multicapa";
        subtitulo = "Tus credenciales, sesión y operaciones están protegidas en web y móvil.";
        elementos = const [
          _InfoFeatureTile(
            icon: Icons.phonelink_lock_rounded,
            title: "Doble Factor (2FA) Configurable",
            subtitle: "Elige dentro de tu sesión entre App Autenticadora (TOTP) o Código por Correo.",
          ),
          _InfoFeatureTile(
            icon: Icons.face_rounded,
            title: "Reconocimiento Facial / Biometría",
            subtitle: "En móvil puedes activar acceso rápido y firma biométrica de pagos y recargas.",
          ),
          _InfoFeatureTile(
            icon: Icons.devices_outlined,
            title: "Control de Sesión Única",
            subtitle: "Protección activa contra sesiones simultáneas no autorizadas y cierre por inactividad.",
          ),
          _InfoFeatureTile(
            icon: Icons.currency_exchange_rounded,
            title: "Respaldo de Fondos",
            subtitle: "Reembolso automático si el proveedor rechaza una operación y conciliación por timeout.",
          ),
        ];
        break;
      case _LoginSection.soporte:
        icono = Icons.support_agent_rounded;
        titulo = "Centro de Ayuda y Soporte";
        subtitulo = "Guía rápida para resolver dudas de acceso, cuenta o transacciones.";
        elementos = const [
          _InfoFeatureTile(
            icon: Icons.key_rounded,
            title: "Recuperación de Contraseña",
            subtitle: "Solicita un código OTP temporal a tu correo registrado si olvidaste tu contraseña.",
          ),
          _InfoFeatureTile(
            icon: Icons.qr_code_2_rounded,
            title: "Reconfiguración de Autenticador",
            subtitle: "Dentro de Perfil → Apariencia y Seguridad puedes vincular un nuevo dispositivo TOTP.",
          ),
          _InfoFeatureTile(
            icon: Icons.fact_check_outlined,
            title: "Aclaraciones de Pagos",
            subtitle: "Ten a la mano tu código UPC y Folio GestoPago del ticket digital enviado a tu correo.",
          ),
        ];
        break;
      case _LoginSection.inicio:
      case _LoginSection.acceso:
        return const SizedBox.shrink();
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620),
      child: GlassCard(
        borderRadius: 26,
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icono, size: 30, color: accent),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitulo,
                        style: TextStyle(fontSize: 13, color: textSecondary, height: 1.35),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            ...elementos.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: item,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                ElevatedButton.icon(
                  onPressed: () => setState(() => _seccionActiva = _LoginSection.acceso),
                  icon: const Icon(Icons.login_rounded),
                  label: const Text("Ir a Iniciar Sesión"),
                ),
                if (_seccionActiva == _LoginSection.soporte)
                  OutlinedButton.icon(
                    onPressed: _irARecuperarPassword,
                    icon: const Icon(Icons.lock_reset_rounded),
                    label: const Text("Recuperar Contraseña"),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: _irARegistro,
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: const Text("Crear Cuenta Nueva"),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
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
    final esPantallaAncha = MediaQuery.sizeOf(context).width >= 860;

    final tarjetaLogin = ConstrainedBox(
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
    );

    final areaPrincipal = Stack(
      children: [
        if (!esPantallaAncha)
          Positioned(
            top: 8,
            left: 12,
            right: 12,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GlassCard(
                      borderRadius: 14,
                      padding: EdgeInsets.zero,
                      child: IconButton(
                        tooltip: "Menú de plataforma",
                        icon: Icon(Icons.menu_rounded, color: textPrimary),
                        onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      "Banca Digital",
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
                ThemeToggleButton(iconColor: textSecondary),
              ],
            ),
          )
        else
          Positioned(
            top: 12,
            right: 18,
            child: ThemeToggleButton(iconColor: textSecondary),
          ),
        Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              esPantallaAncha ? 28 : 68,
              20,
              28,
            ),
            child: _seccionActiva == _LoginSection.inicio
                ? LandingHomeSection(
                    onIniciarSesion: () =>
                        setState(() => _seccionActiva = _LoginSection.acceso),
                    onCrearCuenta: _irARegistro,
                    onVerServicios: () =>
                        setState(() => _seccionActiva = _LoginSection.servicios),
                    onVerSeguridad: () =>
                        setState(() => _seccionActiva = _LoginSection.seguridad),
                  )
                : _seccionActiva == _LoginSection.acceso
                    ? tarjetaLogin
                    : _construirTarjetaSeccionInformativa(context),
          ),
        ),
      ],
    );

    return Scaffold(
      key: _scaffoldKey,
      drawer: esPantallaAncha
          ? null
          : Drawer(
              backgroundColor: Colors.transparent,
              child: GlassBackground(
                child: SafeArea(
                  child: _construirMenuLateral(context, esDrawer: true),
                ),
              ),
            ),
      body: SafeArea(
        child: esPantallaAncha
            ? Row(
                children: [
                  SizedBox(
                    width: 280,
                    child: _construirMenuLateral(context, esDrawer: false),
                  ),
                  Expanded(child: areaPrincipal),
                ],
              )
            : areaPrincipal,
      ),
    );
  }
}

class _MenuNavTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MenuNavTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accentOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? accent.withValues(alpha: 0.14) : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? accent : textSecondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? accent : textPrimary,
                    ),
                  ),
                ),
                if (selected)
                  Icon(Icons.chevron_right_rounded, size: 18, color: accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoFeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _InfoFeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accentOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);
    final borderColor = AppColors.borderOf(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariantOf(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
