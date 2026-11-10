import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/product_model.dart';
import '../../providers/account_provider.dart';
import '../../providers/payment_provider.dart';
import 'receipt_screen.dart';

class RechargeScreen extends StatefulWidget {
  final Producto producto;

  const RechargeScreen({super.key, required this.producto});

  @override
  State<RechargeScreen> createState() => _RechargeScreenState();
}

class _RechargeScreenState extends State<RechargeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _telefonoController = TextEditingController();
  final _montoController = TextEditingController();

  final List<double> _montosRapidos = [20.0, 30.0, 50.0, 100.0, 150.0, 200.0, 500.0];

  @override
  void initState() {
    super.initState();
    if (widget.producto.tienePrecioFijo) {
      _montoController.text = widget.producto.precio.toStringAsFixed(2);
    } else {
      _montoController.text = "100.00";
    }
  }

  @override
  void dispose() {
    _telefonoController.dispose();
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
          content: Text("Saldo disponible insuficiente para cubrir esta recarga."),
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
                "Confirmación de Recarga",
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
                    _FilaResumen(etiqueta: "Compañía:", valor: widget.producto.servicio),
                    const Divider(height: 16),
                    _FilaResumen(etiqueta: "Paquete:", valor: widget.producto.producto),
                    const Divider(height: 16),
                    _FilaResumen(etiqueta: "Número Celular:", valor: _telefonoController.text.trim()),
                    const Divider(height: 16),
                    _FilaResumen(
                      etiqueta: "Importe:",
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

                  Navigator.of(ctx).pop();
                  _procesarRecarga(pin, monto);
                },
                child: const Text("Autorizar Recarga"),
              ),
            ],
          ),
        );
      },
    );
  }

  void _procesarRecarga(String pin, double monto) async {
    final account = context.read<AccountProvider>();
    final payment = context.read<PaymentProvider>();

    final exito = await payment.recargarTiempoAire(
      numCuenta: account.cuentaSeleccionada!.numeroCuenta,
      pinAutorizacion: pin,
      idServicio: widget.producto.idServicio.toString(),
      idProducto: widget.producto.idProducto.toString(),
      telefono: _telefonoController.text.trim(),
      monto: monto,
    );

    if (!mounted) return;

    if (exito && payment.ultimoComprobante != null) {
      if (payment.ultimoComprobante!.saldoRestante != null) {
        account.actualizarSaldoManual(payment.ultimoComprobante!.saldoRestante!);
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ReceiptScreen(comprobante: payment.ultimoComprobante!),
        ),
      );
    } else {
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
            content: Text(payment.errorMessage ?? "No se pudo realizar la recarga."),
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
        title: Text("Recarga ${widget.producto.servicio}"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Resumen Carrier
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

              // Tarjeta de Cuenta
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

              // Campo de Número Celular (10 dígitos exactos)
              TextFormField(
                controller: _telefonoController,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                decoration: const InputDecoration(
                  labelText: "Número Celular",
                  prefixIcon: Icon(Icons.phone_iphone),
                  helperText: "Debe ser exactamente a 10 dígitos numéricos.",
                  counterText: "",
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return "El número de teléfono es obligatorio";
                  final regex = RegExp(r'^\d{10}$');
                  if (!regex.hasMatch(val.trim())) return "Debe contener exactamente 10 dígitos numéricos";
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Selector de Monto / Paquete
              const Text("Selecciona el importe:", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),

              if (widget.producto.tienePrecioFijo)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Paquete Fijo:", style: TextStyle(fontWeight: FontWeight.w600)),
                      Text(
                        Formatters.formatearMoneda(widget.producto.precio),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                    ],
                  ),
                )
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _montosRapidos.map((m) {
                    final isSelected = _montoController.text == m.toStringAsFixed(2);
                    return ChoiceChip(
                      label: Text(Formatters.formatearMoneda(m)),
                      selected: isSelected,
                      selectedColor: AppColors.primary,
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                      onSelected: (_) => setState(() => _montoController.text = m.toStringAsFixed(2)),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 32),

              // Botón de Recarga
              ElevatedButton(
                onPressed: payment.isProcessing ? null : _abrirModalConfirmacionConPin,
                child: payment.isProcessing
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text("Continuar con la Recarga"),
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
