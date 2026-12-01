import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/input_security_validator.dart';
import '../../core/widgets/financial_charts_card.dart';
import '../../core/widgets/glass_widgets.dart';
import '../../models/account_models.dart';
import '../../providers/account_provider.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/payment_provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthProvider>().cargarPerfil();
      context.read<AccountProvider>().cargarCuentas();
      context.read<CatalogProvider>().cargarCatalogo();
      context.read<PaymentProvider>().cargarHistorialExitoso();
    });
  }

  Future<void> _cerrarSesion() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final auth = context.read<AuthProvider>();
    final account = context.read<AccountProvider>();
    final payment = context.read<PaymentProvider>();
    final admin = context.read<AdminProvider>();

    await auth.cerrarSesion();
    account.limpiar();
    payment.limpiar();
    admin.limpiar();

    navigator.pushNamedAndRemoveUntil('/login', (route) => false);
    messenger.showSnackBar(
      const SnackBar(
        content: Text("Saliste de tu sesión correctamente."),
      ),
    );
  }

  Future<void> _sincronizarSaldoDesdeBD({bool mostrarMensajeSinCambios = true}) async {
    final account = context.read<AccountProvider>();
    final notif = context.read<NotificationProvider>();
    final res = await account.actualizarSaldo();
    if (!mounted) return;

    if (!res.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.danger,
          content: Text("No fue posible consultar el saldo actual en base de datos."),
        ),
      );
      return;
    }

    final anterior = res.saldoAnterior ?? 0.0;
    final nuevo = res.saldoNuevo ?? 0.0;
    if ((nuevo - anterior).abs() >= 0.01) {
      final texto = nuevo > anterior
          ? "Abono detectado desde base de datos: nuevo saldo ${Formatters.formatearMoneda(nuevo)}."
          : "Saldo actualizado desde base de datos: ${Formatters.formatearMoneda(nuevo)}.";
      await notif.agregarNotificacion(
        titulo: "Saldo sincronizado desde BD",
        mensaje: texto,
        tipo: nuevo > anterior ? 'success' : 'info',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: nuevo > anterior ? AppColors.success : AppColors.info,
          content: Text(texto),
        ),
      );
    } else if (mostrarMensajeSinCambios) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nuevo <= 0
                ? "Saldo actual: \$0.00. Para agregar saldo, actualiza 'saldo' en la tabla 'cuenta_bancaria' de PostgreSQL y vuelve a sincronizar."
                : "Saldo al día: ${Formatters.formatearMoneda(nuevo)}.",
          ),
        ),
      );
    }
  }

  void _mostrarModalDeposito() {
    final montoController = TextEditingController();
    final conceptoController = TextEditingController(text: "Autodepósito de fondos");
    final claveIdempotencia = "dep-${DateTime.now().microsecondsSinceEpoch}";
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final account = ctx.watch<AccountProvider>();
            return GlassSheet(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 24,
                  right: 24,
                  top: 24,
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
                ),
                child: Form(
                  key: formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.borderOf(ctx),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        "Depositar / Fondear Cuenta",
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Saldo disponible actual: ${Formatters.formatearMoneda(account.saldoActual)}",
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondaryOf(ctx),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        children: [100.0, 500.0, 1000.0, 2000.0].map((monto) {
                          return ActionChip(
                            label: Text(Formatters.formatearMoneda(monto)),
                            onPressed: () {
                              montoController.text = monto.toStringAsFixed(2);
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: montoController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: InputSecurityValidator.montoDecimalFormatters,
                        decoration: const InputDecoration(
                          labelText: "Monto a depositar (MXN)",
                          prefixText: r"$ ",
                          border: OutlineInputBorder(),
                        ),
                        validator: (val) =>
                            InputSecurityValidator.validarMontoSeguro(val),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: conceptoController,
                        maxLength: 80,
                        inputFormatters:
                            InputSecurityValidator.textoSeguroFormatters(80),
                        decoration: const InputDecoration(
                          labelText: "Concepto (opcional)",
                          border: OutlineInputBorder(),
                        ),
                        validator: (val) =>
                            InputSecurityValidator.validarTextoSeguro(
                          val,
                          "El concepto",
                          min: 2,
                          max: 80,
                          obligatorio: false,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: account.isLoading
                            ? null
                            : () async {
                                if (!formKey.currentState!.validate()) return;
                                final monto = double.parse(montoController.text.trim());
                                final accProv = ctx.read<AccountProvider>();
                                final notifProv = ctx.read<NotificationProvider>();
                                final ok = await accProv.depositar(
                                      monto: monto,
                                      concepto: conceptoController.text.trim(),
                                      claveIdempotencia: claveIdempotencia,
                                    );
                                if (!ctx.mounted) return;
                                if (ok) {
                                  await notifProv.agregarNotificacion(
                                        titulo: "Autodepósito acreditado",
                                        mensaje:
                                            "Se acreditaron ${Formatters.formatearMoneda(monto)} a tu cuenta bancaria.",
                                        tipo: 'success',
                                      );
                                  if (!ctx.mounted) return;
                                  Navigator.of(ctx).pop();
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      backgroundColor: AppColors.success,
                                      content: Text(
                                        "Depósito de ${Formatters.formatearMoneda(monto)} acreditado correctamente.",
                                      ),
                                    ),
                                  );
                                } else {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      backgroundColor: AppColors.danger,
                                      content: Text(
                                        accProv.errorMessage ??
                                            "No fue posible realizar el depósito.",
                                      ),
                                    ),
                                  );
                                }
                              },
                        icon: account.isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.add_card_rounded),
                        label: Text(account.isLoading ? "Procesando..." : "Confirmar Depósito"),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _mostrarInfoSaldoBaseDatos() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.storage_rounded, color: AppColors.info),
            SizedBox(width: 10),
            Expanded(child: Text("Recarga de Saldo en Base de Datos")),
          ],
        ),
        content: const Text(
          "Por política del sistema, cuando tu saldo se agote, los abonos se realizan directamente en la base de datos PostgreSQL (columna 'saldo' de la tabla 'cuenta_bancaria').\n\nUna vez actualizado el registro en la BD, presiona 'Sincronizar Saldo (BD)' para reflejarlo al instante en la app.",
          style: TextStyle(fontSize: 13.5, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("Cerrar"),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              _sincronizarSaldoDesdeBD();
            },
            icon: const Icon(Icons.sync_rounded, size: 18),
            label: const Text("Sincronizar ahora"),
          ),
        ],
      ),
    );
  }

  void _mostrarDatosCuenta(CuentaBancaria cuenta) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Consumer<AccountProvider>(
          builder: (ctx, acc, _) {
            final ocultar = acc.ocultarSaldo;
            final clabeEnmascarada = cuenta.clabe.length >= 4
                ? "••••••••••••••${cuenta.clabe.substring(cuenta.clabe.length - 4)}"
                : "••••••••••••••••••";

            return GlassSheet(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.borderOf(ctx),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            "Datos de tu Cuenta Bancaria",
                            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                          ),
                        ),
                        IconButton(
                          tooltip: ocultar ? "Mostrar datos sensibles" : "Ocultar datos sensibles",
                          icon: Icon(
                            ocultar ? Icons.visibility_off : Icons.visibility,
                            color: AppColors.accentOf(ctx),
                          ),
                          onPressed: () => acc.toggleOcultarSaldo(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _DatoCuentaRow(
                      etiqueta: "Número de Cuenta (20 dígitos)",
                      valor: ocultar ? Formatters.enmascararCuenta(cuenta.numeroCuenta) : cuenta.numeroCuenta,
                      copiable: !ocultar,
                    ),
                    const SizedBox(height: 12),
                    _DatoCuentaRow(
                      etiqueta: "CLABE Interbancaria (18 dígitos)",
                      valor: ocultar ? clabeEnmascarada : cuenta.clabe,
                      copiable: !ocultar,
                    ),
                    const SizedBox(height: 12),
                    _DatoCuentaRow(
                      etiqueta: "Saldo Actual",
                      valor: ocultar ? r"$ ••••••" : Formatters.formatearMoneda(cuenta.saldo),
                      copiable: false,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text("Cerrar"),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final account = context.watch<AccountProvider>();
    final payment = context.watch<PaymentProvider>();
    final notif = context.watch<NotificationProvider>();
    final cuenta = account.cuentaSeleccionada;
    final nombreMostrado = auth.perfil?.nombreCompleto.isNotEmpty == true
        ? auth.perfil!.nombreCompleto
        : (auth.correoUsuario ?? "Usuario Bancario");

    return Scaffold(
      appBar: AppBar(
        title: const Text("Banca Digital"),
        automaticallyImplyLeading: false,
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                tooltip: "Notificaciones y Errores",
                onPressed: () => Navigator.of(context).pushNamed('/notifications'),
              ),
              if (notif.noLeidas > 0)
                Positioned(
                  right: 7,
                  top: 7,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.danger,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      notif.noLeidas > 9 ? "9+" : "${notif.noLeidas}",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          if (auth.esAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings_rounded),
              tooltip: "Panel de Administración",
              onPressed: () => Navigator.of(context).pushNamed('/admin'),
            ),
          IconButton(
            icon: const Icon(Icons.person_outline_rounded),
            tooltip: "Mi Perfil y Seguridad",
            onPressed: () => Navigator.of(context).pushNamed('/profile'),
          ),
          const ThemeToggleButton(),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: "Cerrar Sesión",
            onPressed: _cerrarSesion,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            auth.cargarPerfil(),
            account.cargarCuentas(),
            context.read<PaymentProvider>().cargarHistorialExitoso(),
          ]);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20.0),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Saludo
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Bienvenido",
                              style: TextStyle(fontSize: 13, color: AppColors.textSecondaryOf(context)),
                            ),
                            Text(
                              nombreMostrado,
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimaryOf(context),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (auth.perfil != null && auth.correoUsuario != null)
                              Text(
                                auth.correoUsuario!,
                                style: TextStyle(fontSize: 12, color: AppColors.textMutedOf(context)),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.refresh_rounded, color: AppColors.accentOf(context)),
                        tooltip: "Sincronizar saldo desde BD",
                        onPressed: () => _sincronizarSaldoDesdeBD(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Selector de cuentas si tiene múltiples
                  if (account.cuentas.length > 1) ...[
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: account.cuentas.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, idx) {
                          final c = account.cuentas[idx];
                          final selected = cuenta?.numeroCuenta == c.numeroCuenta;
                          return ChoiceChip(
                            label: Text(Formatters.enmascararCuenta(c.numeroCuenta)),
                            selected: selected,
                            onSelected: (_) => account.seleccionarCuenta(c),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Tarjeta Digital Bancaria Glassmorphism
                  GlassCard(
                    borderRadius: 24,
                    blurSigma: 22,
                    padding: const EdgeInsets.all(22),
                    borderColor: Colors.white.withValues(alpha: 0.48),
                    gradient: LinearGradient(
                      colors: AppColors.isDark(context)
                          ? const [
                              Color(0xA60E2954),
                              Color(0x8C0052CC),
                              Color(0x78008F7A),
                            ]
                          : const [
                              Color(0xEA0A2540),
                              Color(0xDC1E3A5F),
                              Color(0xCF0052CC),
                            ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              "CUENTA DE DÉBITO",
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.2,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: (cuenta?.activa ?? true)
                                    ? AppColors.success.withValues(alpha: 0.2)
                                    : AppColors.danger.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                (cuenta?.activa ?? true) ? "ACTIVA" : "INACTIVA",
                                style: TextStyle(
                                  color: (cuenta?.activa ?? true) ? AppColors.success : AppColors.danger,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          cuenta != null
                              ? (account.ocultarSaldo
                                  ? Formatters.enmascararCuenta(cuenta.numeroCuenta)
                                  : cuenta.numeroCuenta)
                              : "•••• •••• •••• ••••",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            letterSpacing: 2.2,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (cuenta != null && cuenta.clabe.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Text(
                                account.ocultarSaldo
                                    ? "CLABE: ••••••••••••••${cuenta.clabe.substring(cuenta.clabe.length > 4 ? cuenta.clabe.length - 4 : 0)}"
                                    : "CLABE: ${cuenta.clabe}",
                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                              const SizedBox(width: 6),
                              InkWell(
                                onTap: () {
                                  Clipboard.setData(ClipboardData(text: cuenta.clabe));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text("CLABE copiada al portapapeles")),
                                  );
                                },
                                child: const Icon(Icons.copy_rounded, size: 14, color: Colors.white70),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Saldo disponible",
                                  style: TextStyle(color: Colors.white70, fontSize: 12),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  account.ocultarSaldo
                                      ? r"$ ••••••"
                                      : Formatters.formatearMoneda(account.saldoActual),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: "Sincronizar saldo desde BD",
                                  icon: const Icon(Icons.sync_rounded, color: Colors.white70),
                                  onPressed: () => _sincronizarSaldoDesdeBD(),
                                ),
                                IconButton(
                                  icon: Icon(
                                    account.ocultarSaldo ? Icons.visibility_off : Icons.visibility,
                                    color: Colors.white70,
                                  ),
                                  onPressed: () => account.toggleOcultarSaldo(),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white.withValues(alpha: 0.16),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                                ),
                                onPressed: cuenta == null ? null : _mostrarModalDeposito,
                                icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                                label: const Text("Depositar / Fondear", style: TextStyle(fontSize: 13)),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: BorderSide(color: Colors.white.withValues(alpha: 0.4)),
                                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                                ),
                                onPressed: cuenta == null ? null : () => _mostrarDatosCuenta(cuenta),
                                icon: const Icon(Icons.info_outline_rounded, size: 18),
                                label: const Text("Datos de Cuenta", style: TextStyle(fontSize: 13)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  if (cuenta != null && account.saldoActual <= 0) ...[
                    GlassCard(
                      borderRadius: 16,
                      padding: const EdgeInsets.all(14),
                      borderColor: AppColors.warning.withValues(alpha: 0.45),
                      child: Row(
                        children: [
                          const Icon(Icons.account_balance_wallet_outlined, color: AppColors.warning),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "Tu saldo disponible es \$0.00. Puedes depositar fondos aquí mismo o sincronizar un abono directo desde la base de datos.",
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textPrimaryOf(context),
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _mostrarModalDeposito,
                            child: const Text("Depositar"),
                          ),
                          IconButton(
                            tooltip: "Información sobre saldo en BD",
                            icon: const Icon(Icons.help_outline_rounded, size: 20),
                            onPressed: _mostrarInfoSaldoBaseDatos,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Gráficos financieros de Ingresos vs. Egresos
                  FinancialChartsCard(
                    saldoActual: account.saldoActual,
                    historialExitoso: payment.historialExitoso,
                    ingresoMensualPerfil: auth.perfil?.informacionLaboral?.ingresoMensual,
                    ocultarMontos: account.ocultarSaldo,
                  ),
                  const SizedBox(height: 24),

                  // Sección: Operaciones Rápidas
                  Text(
                    "Servicios & Comercio",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimaryOf(context)),
                  ),
                  const SizedBox(height: 14),

                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 680;
                      return GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        childAspectRatio: isWide ? 1.85 : 1.35,
                        children: [
                          _ActionCard(
                            title: "Pagos y Recargas",
                            subtitle: "CFE, Telcel, Agua, Internet y más",
                            icon: Icons.storefront_rounded,
                            color: AppColors.accentOf(context),
                            onTap: () => Navigator.of(context).pushNamed('/catalog', arguments: "Todos"),
                          ),
                          _ActionCard(
                            title: "Depositar Fondos",
                            subtitle: "Autodepósito instantáneo a tu cuenta",
                            icon: Icons.account_balance_wallet_rounded,
                            color: AppColors.incomeColorOf(context),
                            onTap: cuenta == null
                                ? () => _sincronizarSaldoDesdeBD()
                                : _mostrarModalDeposito,
                          ),
                          _ActionCard(
                            title: "Notificaciones y Errores",
                            subtitle: notif.noLeidas > 0
                                ? "${notif.noLeidas} avisos sin leer"
                                : "Alertas e historial de errores",
                            icon: Icons.notifications_active_rounded,
                            color: AppColors.info,
                            onTap: () => Navigator.of(context).pushNamed('/notifications'),
                          ),
                          _ActionCard(
                            title: "Historial de Compras",
                            subtitle: "Comprobantes y conciliación",
                            icon: Icons.history_rounded,
                            color: AppColors.warning,
                            onTap: () => Navigator.of(context).pushNamed('/history'),
                          ),
                          _ActionCard(
                            title: "Mi Perfil y Seguridad",
                            subtitle: "Datos y cambio de clave",
                            icon: Icons.manage_accounts_rounded,
                            color: AppColors.isDark(context)
                                ? const Color(0xFF818CF8)
                                : AppColors.primary,
                            onTap: () => Navigator.of(context).pushNamed('/profile'),
                          ),
                          if (auth.esAdmin)
                            _ActionCard(
                              title: "Panel de Administración",
                              subtitle: "Gestionar usuarios, roles y saldos",
                              icon: Icons.admin_panel_settings_rounded,
                              color: AppColors.warning,
                              onTap: () => Navigator.of(context).pushNamed('/admin'),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DatoCuentaRow extends StatelessWidget {
  final String etiqueta;
  final String valor;
  final bool copiable;

  const _DatoCuentaRow({
    required this.etiqueta,
    required this.valor,
    this.copiable = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariantOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(etiqueta, style: TextStyle(fontSize: 11, color: AppColors.textSecondaryOf(context))),
                const SizedBox(height: 2),
                Text(
                  valor,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
              ],
            ),
          ),
          if (copiable)
            IconButton(
              icon: Icon(Icons.copy_rounded, color: AppColors.accentOf(context)),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: valor));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("$etiqueta copiado")),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimaryOf(context),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondaryOf(context),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
