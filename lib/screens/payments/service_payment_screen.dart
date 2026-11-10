import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/product_model.dart';
import '../../providers/account_provider.dart';
import '../../providers/payment_provider.dart';
import 'receipt_screen.dart';

class ServicePaymentScreen extends StatefulWidget {
  final Producto producto;

  const ServicePaymentScreen({super.key, required this.producto});

  @override
  State<ServicePaymentScreen> createState() => _ServicePaymentScreenState();
}

class _ServicePaymentScreenState extends State<ServicePaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _referenciaController = TextEditingController();
  final _montoController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.producto.tienePrecioFijo) {
      _montoController.text = widget.producto.precio.toStringAsFixed(2);
    }
  }

  @override
  void dispose() {
    _referenciaController.dispose();
    _montoController.dispose();
    super.dispose();
  }

  void _abrirModalConfirmacionConPin() {
    if (!_formKey.currentState!.validate()) return;

    final account = context.read<AccountProvider>();
    if (account.cuentaSeleccionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("No tienes una cuenta bancaria activa seleccionada.")),
      );
      return;
    }

    final monto = double.tryParse(_montoController.text.trim()) ?? 0.0;
    if (monto > account.saldoActual) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.danger,
          content: Text("Saldo disponible insuficiente para cubrir esta operación."),
        ),
      );
      return;
    }

    final pinController = TextEditingController(text: "MiPassword123");

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                "Confirmación de Pago",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              const Text(
                "Firma de autorización obligatoria",
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    _FilaResumen(etiqueta: "Servicio:", valor: widget.producto.servicio),
                    const Divider(height: 16),
                    _FilaResumen(etiqueta: "Producto:", valor: widget.producto.producto),
                    const Divider(height: 16),
                    _FilaResumen(etiqueta: "Referencia:", valor: _referenciaController.text.trim()),
                    const Divider(height: 16),
                    _FilaResumen(
                      etiqueta: "Total a Pagar:",
                      valor: Formatters.formatearMoneda(monto),
                      esTotal: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: pinController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: "Contraseña o PIN de Autorización",
                  prefixIcon: Icon(Icons.lock_rounded),
                  hintText: "Ingresa tu contraseña bancaria",
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () async {
                  final pin = pinController.text.trim();
                  if (pin.isEmpty) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(content: Text("Ingresa tu PIN o contraseña de autorización.")),
                    );
                    return;
                  }

                  Navigator.of(ctx).pop(); // Cierra el modal
                  _procesarPago(pin, monto);
                },
                child: const Text("Autorizar y Pagar"),
              ),
            ],
          ),
        );
      },
    );
  }

  void _procesarPago(String pin, double monto) async {
    final account = context.read<AccountProvider>();
    final payment = context.read<PaymentProvider>();

    final exito = await payment.pagarServicio(
      numCuenta: account.cuentaSeleccionada!.numeroCuenta,
      pinAutorizacion: pin,
      idServicio: widget.producto.idServicio.toString(),
      idProducto: widget.producto.idProducto.toString(),
      referencia: _referenciaController.text.trim(),
      monto: monto,
    );

    if (!mounted) return;

    if (exito && payment.ultimoComprobante != null) {
      // Actualizar saldo localmente
      if (payment.ultimoComprobante!.saldoRestante != null) {
        account.actualizarSaldoManual(payment.ultimoComprobante!.saldoRestante!);
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ReceiptScreen(comprobante: payment.ultimoComprobante!),
        ),
      );
    } else {
      // Si fue timeout (quedó en PENDIENTE_CONCILIACION), también mostramos comprobante en advertencia
      if (payment.ultimoComprobante != null && payment.ultimoComprobante!.esPendienteConciliacion) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ReceiptScreen(comprobante: payment.ultimoComprobante!),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.danger,
            content: Text(payment.errorMessage ?? "No se pudo realizar el pago."),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountProvider>();
    final payment = context.watch<PaymentProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.producto.servicio),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Tarjeta Resumen del Servicio
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: widget.producto.colorCategoria.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(widget.producto.icono, color: widget.producto.colorCategoria, size: 28),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.producto.servicio,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.producto.producto,
                            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Tarjeta de Cuenta de Cargo
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Cuenta de cargo:", style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        const SizedBox(height: 2),
                        Text(
                          account.cuentaSeleccionada != null
                              ? Formatters.enmascararCuenta(account.cuentaSeleccionada!.numeroCuenta)
                              : "Sin cuenta activa",
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text("Disponible:", style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        const SizedBox(height: 2),
                        Text(
                          Formatters.formatearMoneda(account.saldoActual),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Campo de Referencia / Número de Contrato
              TextFormField(
                controller: _referenciaController,
                keyboardType: TextInputType.text,
                decoration: InputDecoration(
                  labelText: "Número de Servicio o Contrato",
                  prefixIcon: const Icon(Icons.tag_rounded),
                  helperText: widget.producto.legend ?? "Ingresa la referencia ubicada en tu recibo.",
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return "La referencia del servicio es obligatoria";
                  }
                  if (val.trim().length < 4) {
                    return "La referencia es demasiado corta";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Campo de Monto
              TextFormField(
                controller: _montoController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                readOnly: widget.producto.tienePrecioFijo,
                decoration: InputDecoration(
                  labelText: "Monto a Pagar",
                  prefixIcon: const Icon(Icons.attach_money),
                  helperText: widget.producto.tienePrecioFijo
                      ? "Este servicio cuenta con una tarifa fija establecida."
                      : "Ingresa el importe exacto de tu recibo.",
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return "El monto es obligatorio";
                  final m = double.tryParse(val.trim());
                  if (m == null || m <= 0) return "Ingresa un monto válido mayor a 0";
                  return null;
                },
              ),
              const SizedBox(height: 32),

              // Botón de Pago
              ElevatedButton(
                onPressed: payment.isProcessing ? null : _abrirModalConfirmacionConPin,
                child: payment.isProcessing
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text("Continuar con el Pago"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilaResumen extends StatelessWidget {
  final String etiqueta;
  final String valor;
  final bool esTotal;

  const _FilaResumen({
    required this.etiqueta,
    required this.valor,
    this.esTotal = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          etiqueta,
          style: TextStyle(
            fontSize: esTotal ? 15 : 13,
            color: esTotal ? AppColors.textPrimary : AppColors.textSecondary,
            fontWeight: esTotal ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          valor,
          style: TextStyle(
            fontSize: esTotal ? 18 : 14,
            fontWeight: FontWeight.bold,
            color: esTotal ? AppColors.accent : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
