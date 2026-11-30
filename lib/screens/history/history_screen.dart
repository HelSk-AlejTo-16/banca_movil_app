import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/input_security_validator.dart';
import '../../core/widgets/financial_charts_card.dart';
import '../../core/widgets/glass_widgets.dart';
import '../../models/payment_models.dart';
import '../../models/product_model.dart';
import '../../providers/account_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/payment_provider.dart';
import '../payments/receipt_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = "";

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final payment = context.read<PaymentProvider>();
      payment.cargarHistorialExitoso();
      payment.cargarHistorialPendiente();
      payment.cargarHistorialFallido();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<PagoResponse> _filtrar(List<PagoResponse> items) {
    if (_query.isEmpty) return items;
    final q = _query.toLowerCase();
    return items.where((item) {
      return item.nombreServicio.toLowerCase().contains(q) ||
          item.nombreProducto.toLowerCase().contains(q) ||
          item.referencia.toLowerCase().contains(q) ||
          item.upc.toLowerCase().contains(q) ||
          (item.folioAutorizacion?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final payment = context.watch<PaymentProvider>();
    final account = context.watch<AccountProvider>();
    final auth = context.watch<AuthProvider>();
    final notif = context.watch<NotificationProvider>();
    final exitosos = _filtrar(payment.historialExitoso);
    final pendientes = _filtrar(payment.historialPendiente);
    final fallidos = _filtrar(payment.historialFallido);
    final erroresApp = _query.isEmpty
        ? notif.errores
        : notif.errores
            .where((e) =>
                e.titulo.toLowerCase().contains(_query.toLowerCase()) ||
                e.mensajeUsuario.toLowerCase().contains(_query.toLowerCase()) ||
                e.origen.toLowerCase().contains(_query.toLowerCase()))
            .toList();
    final totalAcumulado = exitosos.fold<double>(0.0, (acc, item) => acc + item.monto);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Historial de Compras"),
          actions: [
            IconButton(
              icon: const Icon(Icons.notifications_outlined),
              tooltip: "Notificaciones",
              onPressed: () => Navigator.of(context).pushNamed('/notifications'),
            ),
            const ThemeToggleButton(),
          ],
          bottom: TabBar(
            labelColor: AppColors.textPrimaryOf(context),
            unselectedLabelColor: AppColors.textSecondaryOf(context),
            indicatorColor: AppColors.accentOf(context),
            tabs: [
              Tab(text: "Exitosas (${payment.historialExitoso.length})"),
              Tab(text: "Conciliación (${payment.historialPendiente.length})"),
              Tab(text: "Errores (${payment.historialFallido.length + notif.errores.length})"),
            ],
          ),
        ),
        body: Column(
          children: [
            GlassSurfaceBar(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: TextField(
                controller: _searchCtrl,
                inputFormatters: InputSecurityValidator.textoSeguroFormatters(80),
                decoration: InputDecoration(
                  hintText: "Buscar por servicio, referencia, folio o UPC...",
                  prefixIcon: Icon(Icons.search, color: AppColors.textSecondaryOf(context)),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = "");
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
                onChanged: (val) => setState(() => _query = val.trim()),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  // Pestaña 1: Compras Exitosas
                  RefreshIndicator(
                    onRefresh: () => payment.cargarHistorialExitoso(),
                    child: payment.isLoadingHistorial
                        ? const Center(child: CircularProgressIndicator())
                        : exitosos.isEmpty
                            ? _EstadoVacio(
                                icono: Icons.receipt_long_rounded,
                                titulo: _query.isEmpty
                                    ? "Sin compras registradas"
                                    : "Sin resultados para '$_query'",
                                subtitulo:
                                    "Tus pagos de servicios y recargas exitosas aparecerán aquí.",
                              )
                            : ListView(
                                padding: const EdgeInsets.all(16),
                                children: [
                                  FinancialChartsCard(
                                    compacto: true,
                                    saldoActual: account.saldoActual,
                                    historialExitoso: payment.historialExitoso,
                                    ingresoMensualPerfil:
                                        auth.perfil?.informacionLaboral?.ingresoMensual,
                                    ocultarMontos: account.ocultarSaldo,
                                  ),
                                  const SizedBox(height: 14),
                                  GlassCard(
                                    borderRadius: 16,
                                    padding: const EdgeInsets.all(14),
                                    margin: const EdgeInsets.only(bottom: 14),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          "${exitosos.length} operaciones exitosas",
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimaryOf(context),
                                          ),
                                        ),
                                        Text(
                                          "Total: ${Formatters.formatearMoneda(totalAcumulado)}",
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.highlightOf(context),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  ...exitosos.map(
                                    (item) => Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: _HistorialCard(
                                        item: item,
                                        onTap: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) => ReceiptScreen(comprobante: item),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                  ),

                  // Pestaña 2: En Conciliación
                  RefreshIndicator(
                    onRefresh: () => payment.cargarHistorialPendiente(),
                    child: payment.isLoadingPendientes
                        ? const Center(child: CircularProgressIndicator())
                        : pendientes.isEmpty
                            ? _EstadoVacio(
                                icono: Icons.verified_outlined,
                                titulo: "Sin operaciones pendientes",
                                subtitulo:
                                    "No tienes pagos pendientes de conciliación por timeout.",
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: pendientes.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final item = pendientes[index];
                                  return _HistorialCard(
                                    item: item,
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => ReceiptScreen(comprobante: item),
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                  ),

                  // Pestaña 3: Historial de Errores y Rechazos
                  RefreshIndicator(
                    onRefresh: () => payment.cargarHistorialFallido(),
                    child: payment.isLoadingFallidos
                        ? const Center(child: CircularProgressIndicator())
                        : (fallidos.isEmpty && erroresApp.isEmpty)
                            ? const _EstadoVacio(
                                icono: Icons.verified_user_outlined,
                                titulo: "Sin errores ni rechazos",
                                subtitulo:
                                    "Cuando una transacción o petición del sistema falle, quedará registrada aquí.",
                              )
                            : ListView(
                                padding: const EdgeInsets.all(16),
                                children: [
                                  if (fallidos.isNotEmpty) ...[
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: Text(
                                        "Transacciones Rechazadas / Revertidas (${fallidos.length})",
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textPrimaryOf(context),
                                        ),
                                      ),
                                    ),
                                    ...fallidos.map(
                                      (item) => Padding(
                                        padding: const EdgeInsets.only(bottom: 12),
                                        child: _HistorialCard(
                                          item: item,
                                          onTap: () {
                                            Navigator.of(context).push(
                                              MaterialPageRoute(
                                                builder: (_) => ReceiptScreen(comprobante: item),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (erroresApp.isNotEmpty) ...[
                                    Padding(
                                      padding: const EdgeInsets.only(top: 6, bottom: 10),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            "Errores de Sistema y Red (${erroresApp.length})",
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.textPrimaryOf(context),
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () => notif.limpiarErrores(),
                                            child: const Text("Limpiar"),
                                          ),
                                        ],
                                      ),
                                    ),
                                    ...erroresApp.map(
                                      (err) => Padding(
                                        padding: const EdgeInsets.only(bottom: 10),
                                        child: GlassCard(
                                          borderRadius: 16,
                                          padding: const EdgeInsets.all(14),
                                          borderColor: AppColors.danger.withValues(alpha: 0.35),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  const Icon(
                                                    Icons.error_outline_rounded,
                                                    color: AppColors.danger,
                                                    size: 20,
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Expanded(
                                                    child: Text(
                                                      err.titulo,
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 14,
                                                        color: AppColors.textPrimaryOf(context),
                                                      ),
                                                    ),
                                                  ),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: AppColors.danger.withValues(alpha: 0.14),
                                                      borderRadius: BorderRadius.circular(6),
                                                    ),
                                                    child: Text(
                                                      err.codigoHttp > 0 ? "HTTP ${err.codigoHttp}" : "RED/APP",
                                                      style: const TextStyle(
                                                        fontSize: 10,
                                                        fontWeight: FontWeight.bold,
                                                        color: AppColors.danger,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                err.mensajeUsuario,
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  color: AppColors.textPrimaryOf(context),
                                                ),
                                              ),
                                              if (err.detalleTecnico.isNotEmpty) ...[
                                                const SizedBox(height: 6),
                                                Text(
                                                  "${err.origen} • ${err.detalleTecnico}",
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: AppColors.textSecondaryOf(context),
                                                  ),
                                                ),
                                              ],
                                              const SizedBox(height: 4),
                                              Text(
                                                Formatters.formatearFecha(err.fecha.toIso8601String()),
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: AppColors.textMutedOf(context),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EstadoVacio extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String subtitulo;

  const _EstadoVacio({
    required this.icono,
    required this.titulo,
    required this.subtitulo,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 90),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariantOf(context),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.borderOf(context)),
                  ),
                  child: Icon(icono, size: 44, color: AppColors.textSecondaryOf(context)),
                ),
                const SizedBox(height: 16),
                Text(
                  titulo,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimaryOf(context),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  subtitulo,
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondaryOf(context)),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HistorialCard extends StatelessWidget {
  final PagoResponse item;
  final VoidCallback onTap;

  const _HistorialCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final esPendiente = item.esPendienteConciliacion;
    final esFallido = item.estado.toUpperCase() == "RECHAZADO" ||
        item.estado.toUpperCase() == "REVERTIDO";
    final colorEstado = esPendiente
        ? AppColors.warning
        : (esFallido ? AppColors.danger : AppColors.success);

    return GlassCard(
      borderRadius: 18,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Row(
        children: [
          ServiceLogoAvatar(
            idServicio: int.tryParse(item.idServicio) ?? 0,
            servicio: item.nombreServicio,
            fallbackIcon: esPendiente
                ? Icons.hourglass_top_rounded
                : (esFallido ? Icons.cancel_rounded : Icons.check_circle_rounded),
            colorCategoria: colorEstado,
            size: 46,
            borderRadius: 14,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.nombreServicio,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.nombreProducto,
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondaryOf(context)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  "Ref: ${Formatters.enmascararReferencia(item.referencia)} • UPC: ${item.upc}",
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textMutedOf(context),
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  Formatters.formatearFecha(item.creadoEn),
                  style: TextStyle(fontSize: 11, color: AppColors.textMutedOf(context)),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Formatters.formatearMoneda(item.monto),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.highlightOf(context),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colorEstado.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  esPendiente
                      ? "CONCILIAR"
                      : (esFallido ? item.estado.toUpperCase() : "EXITOSO"),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: colorEstado,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
