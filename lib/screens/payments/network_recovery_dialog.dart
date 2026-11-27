import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/payment_models.dart';
import '../../providers/account_provider.dart';
import '../../providers/payment_provider.dart';
import 'receipt_screen.dart';

/// Diálogo compartido para verificar y recuperar automáticamente el estado de un pago o recarga
/// cuando el usuario pierde internet a mitad de la transacción.
class NetworkRecoveryDialog extends StatefulWidget {
  final String numCuenta;
  final String idProducto;
  final String referencia;
  final double monto;
  final String etiquetaOperacion;

  const NetworkRecoveryDialog({
    super.key,
    required this.numCuenta,
    required this.idProducto,
    required this.referencia,
    required this.monto,
    required this.etiquetaOperacion,
  });

  /// Muestra el diálogo y, si la operación sí se procesó en el servidor, navega al comprobante.
  static Future<void> mostrar(
    BuildContext context, {
    required String numCuenta,
    required String idProducto,
    required String referencia,
    required double monto,
    required String etiquetaOperacion,
  }) async {
    final comprobante = await showDialog<PagoResponse>(
      context: context,
      barrierDismissible: false,
      builder: (_) => NetworkRecoveryDialog(
        numCuenta: numCuenta,
        idProducto: idProducto,
        referencia: referencia,
        monto: monto,
        etiquetaOperacion: etiquetaOperacion,
      ),
    );

    if (!context.mounted) return;
    if (comprobante != null) {
      if (comprobante.saldoRestante != null) {
        context.read<AccountProvider>().actualizarSaldoManual(comprobante.saldoRestante!);
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => ReceiptScreen(comprobante: comprobante)),
      );
    }
  }

  @override
  State<NetworkRecoveryDialog> createState() => _NetworkRecoveryDialogState();
}

class _NetworkRecoveryDialogState extends State<NetworkRecoveryDialog> {
  bool _verificando = false;
  String? _avisoSinRed;

  Future<void> _verificarOperacion() async {
    setState(() {
      _verificando = true;
      _avisoSinRed = null;
    });

    final account = context.read<AccountProvider>();
    final payment = context.read<PaymentProvider>();

    await account.actualizarSaldo();
    final resultado = await payment.verificarOperacionTrasCorteRed(
      numCuenta: widget.numCuenta,
      idProducto: widget.idProducto,
      referencia: widget.referencia,
      monto: widget.monto,
    );

    if (!mounted) return;
    setState(() => _verificando = false);

    if (!resultado.consultaExitosa) {
      setState(() {
        _avisoSinRed =
            "Sigue sin haber conexión a internet. Conéctate a Wi-Fi o datos móviles y vuelve a presionar Verificar.";
      });
      return;
    }

    if (resultado.comprobanteRecuperado != null) {
      Navigator.of(context).pop(resultado.comprobanteRecuperado);
    } else {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.success,
          duration: Duration(seconds: 5),
          content: Text(
            "Verificado: no se realizó ningún cargo a tu cuenta. Tu saldo está intacto y puedes intentar nuevamente.",
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.wifi_off_rounded, color: AppColors.warning, size: 34),
          ),
          const SizedBox(height: 12),
          Text(
            "Conexión interrumpida",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: textPrimary),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            "Se perdió la conexión mientras procesábamos ${widget.etiquetaOperacion} por ${Formatters.formatearMoneda(widget.monto)}.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.5, color: textPrimary, height: 1.4),
          ),
          const SizedBox(height: 10),
          Text(
            "Tu cuenta está protegida contra cobros duplicados. Cuando regrese tu internet, verifica el estado antes de reintentar.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: textSecondary, height: 1.35),
          ),
          if (_avisoSinRed != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
              ),
              child: Text(
                _avisoSinRed!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: textPrimary, height: 1.3),
              ),
            ),
          ],
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton.icon(
              onPressed: _verificando ? null : _verificarOperacion,
              icon: _verificando
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: isDark ? const Color(0xFF04111F) : Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.sync_rounded, size: 18),
              label: Text(_verificando ? "Verificando..." : "Verificar si se aplicó"),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: _verificando ? null : () => Navigator.of(context).pop(),
              child: Text("Cerrar por ahora", style: TextStyle(color: textSecondary)),
            ),
          ],
        ),
      ],
    );
  }
}
