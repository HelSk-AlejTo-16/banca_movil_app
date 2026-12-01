import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/glass_widgets.dart';
import '../../models/payment_models.dart';
import '../../models/product_model.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/payment_provider.dart';

class ReceiptScreen extends StatelessWidget {
  final PagoResponse comprobante;
  final String? legendFallback;

  const ReceiptScreen({
    super.key,
    required this.comprobante,
    this.legendFallback,
  });

  @override
  Widget build(BuildContext context) {
    final payment = context.watch<PaymentProvider>();
    final catalog = context.watch<CatalogProvider>();
    final esExitoso = comprobante.esExitoso;
    final esPendiente = comprobante.esPendienteConciliacion;
    String limpiarLegend(String? raw) =>
        (raw ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
    final leyendaDirecta = limpiarLegend(comprobante.legend);
    final leyendaExtra = limpiarLegend(legendFallback);
    final leyendaComprobante = leyendaDirecta.isNotEmpty
        ? leyendaDirecta
        : (leyendaExtra.isNotEmpty
            ? leyendaExtra
            : limpiarLegend(
                catalog.buscarLegendPorIdProducto(comprobante.idProducto),
              ));
    final subtituloLimpio = () {
      final raw = (comprobante.mensaje ?? '').trim();
      if (raw.isEmpty) {
        return esExitoso ? "Tu pago ha sido confirmado por el proveedor." : "En proceso.";
      }
      if (!esExitoso) return raw;
      final sinDuplicado = raw
          .replaceAll("Enviamos el ticket digital a tu correo electrónico.", "")
          .trim();
      return sinDuplicado.isEmpty
          ? "Tu pago ha sido confirmado por el proveedor."
          : sinDuplicado;
    }();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.of(context).pushNamedAndRemoveUntil('/dashboard', (route) => false);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Comprobante de Operación"),
          automaticallyImplyLeading: false,
          actions: [
            const ThemeToggleButton(),
            IconButton(
              icon: const Icon(Icons.close_rounded),
              onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil('/dashboard', (route) => false),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Icono de Estado
              Center(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: esExitoso
                        ? AppColors.success.withValues(alpha: 0.16)
                        : (esPendiente ? AppColors.warning.withValues(alpha: 0.16) : AppColors.danger.withValues(alpha: 0.16)),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    esExitoso
                        ? Icons.check_circle_rounded
                        : (esPendiente ? Icons.hourglass_top_rounded : Icons.cancel_rounded),
                    color: esExitoso
                        ? AppColors.success
                        : (esPendiente ? AppColors.warning : AppColors.danger),
                    size: 60,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                esExitoso
                    ? "¡Operación Exitosa!"
                    : (esPendiente ? "Operación en Conciliación" : "Transacción Rechazada"),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimaryOf(context),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                subtituloLimpio,
                style: TextStyle(fontSize: 13, color: AppColors.textSecondaryOf(context)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // Importe Destacado
              Center(
                child: Text(
                  Formatters.formatearMoneda(comprobante.monto),
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    color: esExitoso ? AppColors.highlightOf(context) : AppColors.textPrimaryOf(context),
                  ),
                ),
              ),
              if (esExitoso) ...[
                const SizedBox(height: 12),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.success.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.mark_email_read_outlined,
                          size: 16,
                          color: AppColors.incomeColorOf(context),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            "Ticket digital enviado a tu correo registrado",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.incomeColorOf(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 28),

              // Tarjeta Ticket Detallada Glass
              GlassCard(
                borderRadius: 22,
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        ServiceLogoAvatar(
                          idServicio: int.tryParse(comprobante.idServicio) ?? 0,
                          servicio: comprobante.nombreServicio,
                          fallbackIcon: CatalogVisualHelper.iconoDe(2, comprobante.nombreServicio),
                          colorCategoria: CatalogVisualHelper.colorDeCategoria(
                            CatalogVisualHelper.clasificarCategoria(2, comprobante.nombreServicio),
                          ),
                          size: 44,
                          borderRadius: 12,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                comprobante.nombreServicio,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppColors.textPrimaryOf(context),
                                ),
                              ),
                              Text(
                                comprobante.nombreProducto,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondaryOf(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 22),
                    _ItemTicket(etiqueta: "Servicio / Compañía", valor: comprobante.nombreServicio),
                    const Divider(height: 20),
                    _ItemTicket(etiqueta: "Concepto", valor: comprobante.nombreProducto),
                    const Divider(height: 20),
                    _ItemTicket(etiqueta: "Referencia / Celular", valor: Formatters.enmascararReferencia(comprobante.referencia)),
                    const Divider(height: 20),
                    _ItemTicket(etiqueta: "Código UPC (Idempotencia)", valor: comprobante.upc),
                    if (comprobante.folioAutorizacion != null && comprobante.folioAutorizacion!.isNotEmpty) ...[
                      const Divider(height: 20),
                      _ItemTicket(etiqueta: "Folio de Autorización", valor: comprobante.folioAutorizacion!),
                    ],
                    if (comprobante.folioTransaccionGp != null && comprobante.folioTransaccionGp!.isNotEmpty) ...[
                      const Divider(height: 20),
                      _ItemTicket(etiqueta: "Folio GestoPago", valor: comprobante.folioTransaccionGp!),
                    ],
                    const Divider(height: 20),
                    _ItemTicket(etiqueta: "Fecha y Hora", valor: Formatters.formatearFecha(comprobante.creadoEn)),
                    if (comprobante.saldoRestante != null) ...[
                      const Divider(height: 20),
                      _ItemTicket(etiqueta: "Nuevo Saldo Disponible", valor: Formatters.formatearMoneda(comprobante.saldoRestante!)),
                    ],
                    if (leyendaComprobante.isNotEmpty) ...[
                      const Divider(height: 22),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: AppColors.info.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.info.withValues(alpha: 0.28),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.info_outline_rounded,
                                size: 17,
                                color: AppColors.info,
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Leyenda / Información del Servicio",
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimaryOf(context),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    leyendaComprobante,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      height: 1.45,
                                      color: AppColors.textSecondaryOf(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // Botón especial de conciliación si quedó en timeout
              if (esPendiente) ...[
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.warning,
                    foregroundColor: Colors.white,
                  ),
                  icon: payment.isProcessing
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.sync_rounded),
                  label: const Text("Verificar y Conciliar Transacción"),
                  onPressed: payment.isProcessing
                      ? null
                      : () async {
                          final ok = await payment.conciliarOperacion(comprobante.upc);
                          if (context.mounted && ok && payment.ultimoComprobante != null) {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => ReceiptScreen(comprobante: payment.ultimoComprobante!),
                              ),
                            );
                          }
                        },
                ),
                const SizedBox(height: 12),
              ],

              // Botón de Volver al Inicio
              ElevatedButton(
                onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil('/dashboard', (route) => false),
                child: const Text("Volver al Inicio"),
              ),
              const SizedBox(height: 12),

              // Botón Ver Historial
              OutlinedButton(
                onPressed: () => Navigator.of(context).pushReplacementNamed('/history'),
                child: const Text("Ver en Historial"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemTicket extends StatelessWidget {
  final String etiqueta;
  final String valor;

  const _ItemTicket({required this.etiqueta, required this.valor});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiqueta,
          style: TextStyle(fontSize: 13, color: AppColors.textSecondaryOf(context)),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            valor,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimaryOf(context),
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}
