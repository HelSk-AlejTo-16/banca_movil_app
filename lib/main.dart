import 'dart:async';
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

class _BancaAppState extends State<BancaApp> {
  static const Duration _tiempoInactividad = Duration(minutes: 5);

  Timer? _inactivityTimer;
  DateTime _ultimaActividad = DateTime.now();
  bool _estaAutenticado = false;
  StreamSubscription<String>? _sessionSub;

  @override
  void initState() {
    super.initState();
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
    HardwareKeyboard.instance.removeHandler(_onKeyEvent);
    _sessionSub?.cancel();
    super.dispose();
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
          "Por tu seguridad, la sesión se cerró automáticamente tras 5 minutos de inactividad.",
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
                child: GlassBackground(
                  child: child ?? const SizedBox.shrink(),
                ),
              );
            },
            initialRoute: '/login',
            onGenerateRoute: (settings) {
              switch (settings.name) {
                case '/login':
                  return MaterialPageRoute(builder: (_) => const LoginScreen());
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
