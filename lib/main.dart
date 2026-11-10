import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'providers/account_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/catalog_provider.dart';
import 'providers/payment_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/catalog/catalog_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/history/history_screen.dart';
import 'services/api_client.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BancaApp());
}

class BancaApp extends StatefulWidget {
  const BancaApp({super.key});

  @override
  State<BancaApp> createState() => _BancaAppState();
}

class _BancaAppState extends State<BancaApp> {
  @override
  void initState() {
    super.initState();
    // Escuchar el evento de expulsión de sesión única desde el servidor
    ApiClient().onSessionExpired.listen((mensaje) {
      if (navigatorKey.currentContext != null) {
        final auth = navigatorKey.currentContext!.read<AuthProvider>();
        auth.forzarExpulsion(mensaje);
        navigatorKey.currentState?.pushNamedAndRemoveUntil('/login', (route) => false);
        ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
          SnackBar(
            backgroundColor: Colors.redAccent,
            duration: const Duration(seconds: 5),
            content: Text(mensaje),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..checkSession()),
        ChangeNotifierProvider(create: (_) => AccountProvider()),
        ChangeNotifierProvider(create: (_) => CatalogProvider()),
        ChangeNotifierProvider(create: (_) => PaymentProvider()),
      ],
      child: MaterialApp(
        title: 'Banca Digital & Pagos GestoPago',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        navigatorKey: navigatorKey,
        initialRoute: '/login',
        onGenerateRoute: (settings) {
          switch (settings.name) {
            case '/login':
              return MaterialPageRoute(builder: (_) => const LoginScreen());
            case '/dashboard':
              return MaterialPageRoute(builder: (_) => const DashboardScreen());
            case '/catalog':
              final category = settings.arguments as String?;
              return MaterialPageRoute(builder: (_) => CatalogScreen(initialCategory: category));
            case '/history':
              return MaterialPageRoute(builder: (_) => const HistoryScreen());
            default:
              return MaterialPageRoute(builder: (_) => const LoginScreen());
          }
        },
      ),
    );
  }
}
