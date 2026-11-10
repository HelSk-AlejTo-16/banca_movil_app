import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/payment_models.dart';
import '../../providers/payment_provider.dart';

class ReceiptScreen extends StatelessWidget {
  final PagoResponse comprobante;

  const ReceiptScreen({super.key, required this.comprobante});

  @override
  Widget build(BuildContext context) {
    final payment = context.watch<PaymentProvider>();
    final esExitoso = comprobante.esExitoso;
    final esPendiente = comprobante.esPendienteConciliacion;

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
                        ? AppColors.success.withValues(alpha: 0.14)
                        : (esPendiente ? AppColors.warning.withValues(alpha: 0.14) : AppColors.danger.withValues(alpha: 0.14)),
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
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                comprobante.mensaje ?? (esExitoso ? "Tu pago ha sido confirmado por el proveedor." : "En proceso."),
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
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
                    color: esExitoso ? AppColors.primary : AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Tarjeta Ticket Detallada
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4)),
                  ],
                ),
                child: Column(
                  children: [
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
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            valor,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}
