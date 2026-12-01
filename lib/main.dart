import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/glass_widgets.dart';
import 'providers/account_provider.dart';
import 'providers/admin_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/catalog_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/payment_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/catalog/catalog_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/history/history_screen.dart';
import 'screens/notifications/notifications_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'services/api_client.dart';
import 'services/biometric_service.dart';
import 'services/storage_service.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_MX', null);
  runApp(const BancaApp());
}

class BancaApp extends StatefulWidget {
  const BancaApp({super.key});

  @override
  State<BancaApp> createState() => _BancaAppState();
}

class _BancaAppState extends State<BancaApp> with WidgetsBindingObserver {
  static const Duration _tiempoInactividad = Duration(minutes: 5);
  static const Duration _tiempoParaBloqueoBiometrico = Duration(seconds: 15);

  Timer? _inactivityTimer;
  DateTime _ultimaActividad = DateTime.now();
  bool _estaAutenticado = false;
  StreamSubscription<String>? _sessionSub;
  DateTime? _pausadoEn;
  bool _bloqueoBiometricoActivo = false;
  bool _desbloqueandoBiometria = false;
  String _etiquetaBiometria = "Rostro / Biometría";

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_onKeyEvent);

    // Escuchar el evento de expulsión de sesión única desde el servidor
    _sessionSub = ApiClient().onSessionExpired.listen((mensaje) {
      final ctx = navigatorKey.currentContext;
      if (ctx == null || !ctx.mounted) return;
      _cancelarTemporizadorInactividad();
      ctx.read<AuthProvider>().forzarExpulsion(mensaje);
      ctx.read<AccountProvider>().limpiar();
      ctx.read<PaymentProvider>().limpiar();
      ctx.read<AdminProvider>().limpiar();
      navigatorKey.currentState?.pushNamedAndRemoveUntil('/login', (route) => false);
      ScaffoldMessenger.of(ctx).showSnackBar(
        SnackBar(
          backgroundColor: Colors.redAccent,
          duration: const Duration(seconds: 5),
          content: Text(mensaje),
        ),
      );
    });
  }

  @override
  void dispose() {
    _cancelarTemporizadorInactividad();
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_onKeyEvent);
    _sessionSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (kIsWeb || !_estaAutenticado || BiometricService.autenticacionEnCurso) return;

    final recienAutenticado = BiometricService.ultimaAutenticacionExitosa != null &&
        DateTime.now().difference(BiometricService.ultimaAutenticacionExitosa!).inSeconds < 3;
    if (recienAutenticado) return;

    if (state == AppLifecycleState.paused) {
      _pausadoEn ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed && _pausadoEn != null) {
      final ausencia = DateTime.now().difference(_pausadoEn!);
      _pausadoEn = null;
      if (ausencia >= _tiempoParaBloqueoBiometrico && !_bloqueoBiometricoActivo) {
        _verificarBloqueoAlReanudar();
      }
    }
  }

  Future<void> _verificarBloqueoAlReanudar() async {
    final activa = await StorageService.esBiometriaHabilitada();
    if (!activa) return;
    final disponible = await BiometricService.estaDisponibleEnDispositivo();
    if (!disponible || !mounted || !_estaAutenticado) return;
    final etiqueta = await BiometricService.obtenerEtiquetaBiometria();
    if (!mounted) return;
    setState(() {
      _etiquetaBiometria = etiqueta;
      _bloqueoBiometricoActivo = true;
    });
    await _desbloquearConBiometria();
  }

  Future<void> _desbloquearConBiometria() async {
    if (_desbloqueandoBiometria) return;
    setState(() => _desbloqueandoBiometria = true);
    final res = await BiometricService.autenticar(
      motivo: "Usa tu $_etiquetaBiometria para desbloquear Banca Digital",
    );
    if (!mounted) return;
    setState(() {
      _desbloqueandoBiometria = false;
      if (res.autenticado) {
        _bloqueoBiometricoActivo = false;
        _pausadoEn = null;
      }
    });
  }

  Future<void> _cerrarSesionDesdeBloqueo() async {
    final ctx = navigatorKey.currentContext;
    setState(() {
      _bloqueoBiometricoActivo = false;
      _pausadoEn = null;
    });
    if (ctx == null || !ctx.mounted) return;
    _cancelarTemporizadorInactividad();
    await ctx.read<AuthProvider>().cerrarSesion();
    if (!ctx.mounted) return;
    ctx.read<AccountProvider>().limpiar();
    ctx.read<PaymentProvider>().limpiar();
    ctx.read<AdminProvider>().limpiar();
    navigatorKey.currentState?.pushNamedAndRemoveUntil('/login', (route) => false);
  }

  bool _onKeyEvent(KeyEvent _) {
    _registrarActividad();
    return false;
  }

  void _registrarActividad() {
    if (!_estaAutenticado) return;

    final ahora = DateTime.now();
    if (_inactivityTimer != null &&
        ahora.difference(_ultimaActividad).inSeconds < 1) {
      return;
    }

    _ultimaActividad = ahora;
    _reiniciarTemporizadorInactividad();
  }

  void _reiniciarTemporizadorInactividad() {
    _inactivityTimer?.cancel();
    if (!_estaAutenticado) return;
    _inactivityTimer = Timer(_tiempoInactividad, _cerrarSesionPorInactividad);
  }

  void _cancelarTemporizadorInactividad() {
    _inactivityTimer?.cancel();
    _inactivityTimer = null;
  }

  Future<void> _cerrarSesionPorInactividad() async {
    final ctx = navigatorKey.currentContext;
    if (ctx == null || !ctx.mounted) return;

    final auth = ctx.read<AuthProvider>();
    if (!auth.isAuthenticated) {
      _cancelarTemporizadorInactividad();
      return;
    }

    _cancelarTemporizadorInactividad();
    await auth.cerrarSesion();
    if (!ctx.mounted) return;
    ctx.read<AccountProvider>().limpiar();
    ctx.read<PaymentProvider>().limpiar();
    ctx.read<AdminProvider>().limpiar();
    navigatorKey.currentState?.pushNamedAndRemoveUntil('/login', (route) => false);
    ScaffoldMessenger.of(ctx).showSnackBar(
      const SnackBar(
        backgroundColor: AppColors.warning,
        duration: Duration(seconds: 5),
        content: Text(
          "Por tu seguridad, se cerró tu sesión automáticamente por inactividad.",
        ),
      ),
    );
  }

  void _sincronizarEstadoSesion(bool authenticated) {
    if (authenticated == _estaAutenticado) return;
    _estaAutenticado = authenticated;
    if (authenticated) {
      _ultimaActividad = DateTime.now();
      _reiniciarTemporizadorInactividad();
    } else {
      _pausadoEn = null;
      _bloqueoBiometricoActivo = false;
      _cancelarTemporizadorInactividad();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()..cargarPreferencia()),
        ChangeNotifierProvider(create: (_) => AuthProvider()..checkSession()),
        ChangeNotifierProvider(create: (_) => AccountProvider()..cargarPreferenciaPrivacidad()),
        ChangeNotifierProvider(create: (_) => CatalogProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()..cargarPersistidos()),
        ChangeNotifierProvider(create: (_) => PaymentProvider()),
        ChangeNotifierProvider(create: (_) => AdminProvider()),
      ],
      child: Consumer2<ThemeProvider, AuthProvider>(
        builder: (context, themeProvider, authProvider, _) {
          _sincronizarEstadoSesion(authProvider.isAuthenticated);

          return MaterialApp(
            title: 'Banca Digital & Pagos GestoPago',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            navigatorKey: navigatorKey,
            builder: (context, child) {
              return Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (_) => _registrarActividad(),
                onPointerMove: (_) => _registrarActividad(),
                onPointerSignal: (_) => _registrarActividad(),
                child: Stack(
                  children: [
                    GlassBackground(
                      child: child ?? const SizedBox.shrink(),
                    ),
                    if (_bloqueoBiometricoActivo && _estaAutenticado)
                      Positioned.fill(
                        child: GlassBackground(
                          child: Scaffold(
                            backgroundColor: Colors.transparent,
                            body: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 380),
                                  child: GlassCard(
                                    borderRadius: 24,
                                    padding: const EdgeInsets.all(24),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        const Icon(
                                          Icons.face_rounded,
                                          size: 56,
                                          color: AppColors.primary,
                                        ),
                                        const SizedBox(height: 14),
                                        const Text(
                                          "Banca Digital protegida",
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          "Confirma tu $_etiquetaBiometria para continuar.",
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: AppColors.textSecondaryOf(context),
                                          ),
                                        ),
                                        const SizedBox(height: 20),
                                        ElevatedButton.icon(
                                          onPressed: _desbloqueandoBiometria
                                              ? null
                                              : _desbloquearConBiometria,
                                          icon: const Icon(Icons.face_rounded),
                                          label: Text(
                                            _desbloqueandoBiometria
                                                ? "Verificando..."
                                                : "Desbloquear con $_etiquetaBiometria",
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        TextButton(
                                          onPressed: _cerrarSesionDesdeBloqueo,
                                          child: const Text("Cerrar sesión"),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
            initialRoute: '/',
            onGenerateRoute: (settings) {
              switch (settings.name) {
                case '/':
                  return MaterialPageRoute(builder: (_) => const LoginScreen());
                case '/login':
                  return MaterialPageRoute(
                    builder: (_) => const LoginScreen(abrirDirectoEnLogin: true),
                  );
                case '/register':
                  return MaterialPageRoute(builder: (_) => const RegisterScreen());
                case '/dashboard':
                  return MaterialPageRoute(builder: (_) => const DashboardScreen());
                case '/catalog':
                  final category = settings.arguments as String?;
                  return MaterialPageRoute(
                    builder: (_) => CatalogScreen(initialCategory: category),
                  );
                case '/history':
                  return MaterialPageRoute(builder: (_) => const HistoryScreen());
                case '/notifications':
                  return MaterialPageRoute(builder: (_) => const NotificationsScreen());
                case '/profile':
                  return MaterialPageRoute(builder: (_) => const ProfileScreen());
                case '/admin':
                  return MaterialPageRoute(builder: (_) => const AdminDashboardScreen());
                default:
                  return MaterialPageRoute(builder: (_) => const LoginScreen());
              }
            },
          );
        },
      ),
    );
  }
}
