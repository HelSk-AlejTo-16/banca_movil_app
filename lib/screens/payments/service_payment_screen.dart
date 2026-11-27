import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/glass_widgets.dart';
import '../../models/product_model.dart';
import '../../providers/account_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/payment_provider.dart';
import 'network_recovery_dialog.dart';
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

  void _mostrarDepositoRapido(double montoNecesario) {
    final account = context.read<AccountProvider>();
    final faltante = (montoNecesario - account.saldoActual).clamp(10.0, 50000.0);
    final montoController = TextEditingController(text: faltante.toStringAsFixed(2));
    final claveIdempotencia = "srv-dep-${DateTime.now().microsecondsSinceEpoch}";
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.add_card_rounded, color: AppColors.accent),
            SizedBox(width: 10),
            Expanded(child: Text("Depositar para completar pago")),
          ],
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Saldo actual: ${Formatters.formatearMoneda(account.saldoActual)}\nNecesitas ${Formatters.formatearMoneda(montoNecesario)} para pagar ${widget.producto.servicio}.",
                style: const TextStyle(fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: montoController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: "Monto a depositar (MXN)",
                  prefixText: r"$ ",
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  final m = double.tryParse((val ?? '').trim());
                  if (m == null || m <= 0) {
                    return "Ingresa un monto mayor a 0";
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("Cancelar"),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final montoDep = double.parse(montoController.text.trim());
              Navigator.of(ctx).pop();

              final ok = await account.depositar(
                monto: montoDep,
                concepto: "Autodepósito rápido para pago de servicio",
                claveIdempotencia: claveIdempotencia,
              );
              if (!mounted) return;
              if (ok) {
                await context.read<NotificationProvider>().agregarNotificacion(
                      titulo: "Autodepósito acreditado",
                      mensaje:
                          "Se acreditaron ${Formatters.formatearMoneda(montoDep)} para tu pago de ${widget.producto.servicio}.",
                      tipo: 'success',
                    );
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: AppColors.success,
                    content: Text(
                      "Depósito acreditado. Nuevo saldo: ${Formatters.formatearMoneda(account.saldoActual)}",
                    ),
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: AppColors.danger,
                    content: Text(
                      account.errorMessage ?? "No fue posible depositar fondos.",
                    ),
                  ),
                );
              }
            },
            icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
            label: const Text("Depositar ahora"),
          ),
        ],
      ),
    );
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
      context.read<NotificationProvider>().agregarNotificacion(
            titulo: "Saldo insuficiente para pago de servicio",
            mensaje:
                "Intentaste pagar ${Formatters.formatearMoneda(monto)} a ${widget.producto.servicio} con saldo ${Formatters.formatearMoneda(account.saldoActual)}.",
            tipo: 'warning',
          );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.warning,
          duration: const Duration(seconds: 6),
          content: Text(
            "Saldo insuficiente (${Formatters.formatearMoneda(account.saldoActual)}). Deposita fondos para continuar.",
          ),
          action: SnackBarAction(
            label: "Depositar",
            textColor: Colors.white,
            onPressed: () => _mostrarDepositoRapido(monto),
          ),
        ),
      );
      return;
    }

    final pinController = TextEditingController();
    bool obscurePin = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return GlassSheet(
              child: Padding(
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
                          color: AppColors.borderOf(ctx),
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
                  Text(
                    "Firma de autorización obligatoria",
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondaryOf(ctx)),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariantOf(ctx),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.borderOf(ctx)),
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
                    obscureText: obscurePin,
                    decoration: InputDecoration(
                      labelText: "Contraseña o PIN de Autorización",
                      prefixIcon: const Icon(Icons.lock_rounded),
                      hintText: "Ingresa tu contraseña bancaria",
                      suffixIcon: IconButton(
                        icon: Icon(obscurePin ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setModalState(() => obscurePin = !obscurePin),
                      ),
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
              ),
            );
          },
        );
      },
    );
  }

  void _procesarPago(String pin, double monto) async {
    final account = context.read<AccountProvider>();
    final payment = context.read<PaymentProvider>();
    final notif = context.read<NotificationProvider>();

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
      notif.agregarNotificacion(
        titulo: "Pago exitoso (${widget.producto.servicio})",
        mensaje:
            "Pago de ${Formatters.formatearMoneda(monto)} para ${widget.producto.producto} completado.",
        tipo: 'success',
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ReceiptScreen(comprobante: payment.ultimoComprobante!),
        ),
      );
    } else {
      // Si fue timeout (quedó en PENDIENTE_CONCILIACION), también mostramos comprobante en advertencia
      if (payment.ultimoComprobante != null && payment.ultimoComprobante!.esPendienteConciliacion) {
        notif.agregarNotificacion(
          titulo: "Pago en conciliación (${widget.producto.servicio})",
          mensaje:
              "El pago de ${Formatters.formatearMoneda(monto)} quedó en validación por tiempo de espera.",
          tipo: 'warning',
        );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ReceiptScreen(comprobante: payment.ultimoComprobante!),
          ),
        );
      } else if (payment.ultimoFalloFueRed) {
        await NetworkRecoveryDialog.mostrar(
          context,
          numCuenta: account.cuentaSeleccionada!.numeroCuenta,
          idProducto: widget.producto.idProducto.toString(),
          referencia: _referenciaController.text.trim(),
          monto: monto,
          etiquetaOperacion: "tu pago de ${widget.producto.servicio}",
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
    final isDark = AppColors.isDark(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.producto.servicio),
        actions: const [ThemeToggleButton()],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Tarjeta Resumen del Servicio Glass
              GlassCard(
                borderRadius: 18,
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    ServiceLogoAvatar(
                      idServicio: widget.producto.idServicio,
                      servicio: widget.producto.servicio,
                      fallbackIcon: widget.producto.icono,
                      colorCategoria: widget.producto.colorCategoria,
                      logoUrl: widget.producto.logoUrl,
                      size: 52,
                      borderRadius: 14,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.producto.servicio,
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textPrimary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.producto.producto,
                            style: TextStyle(fontSize: 13, color: textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Tarjeta de Cuenta de Cargo Glass
              GlassCard(
                borderRadius: 16,
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Cuenta de cargo:", style: TextStyle(fontSize: 12, color: textSecondary)),
                        const SizedBox(height: 2),
                        Text(
                          account.cuentaSeleccionada != null
                              ? Formatters.enmascararCuenta(account.cuentaSeleccionada!.numeroCuenta)
                              : "Sin cuenta activa",
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textPrimary),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text("Disponible:", style: TextStyle(fontSize: 12, color: textSecondary)),
                        const SizedBox(height: 2),
                        Text(
                          Formatters.formatearMoneda(account.saldoActual),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppColors.highlightOf(context),
                          ),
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
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: isDark ? const Color(0xFF04111F) : Colors.white,
                          strokeWidth: 2,
                        ),
                      )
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
            color: esTotal ? AppColors.textPrimaryOf(context) : AppColors.textSecondaryOf(context),
            fontWeight: esTotal ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          valor,
          style: TextStyle(
            fontSize: esTotal ? 18 : 14,
            fontWeight: FontWeight.bold,
            color: esTotal ? AppColors.accentOf(context) : AppColors.textPrimaryOf(context),
          ),
        ),
      ],
    );
  }
}
