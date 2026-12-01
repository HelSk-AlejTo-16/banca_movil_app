import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/input_security_validator.dart';
import '../../core/widgets/glass_widgets.dart';
import '../../models/product_model.dart';
import '../../providers/account_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/payment_provider.dart';
import '../../services/biometric_service.dart';
import '../../services/storage_service.dart';
import 'network_recovery_dialog.dart';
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

  void _mostrarDepositoRapido(double montoNecesario) {
    final account = context.read<AccountProvider>();
    final faltante = (montoNecesario - account.saldoActual).clamp(10.0, 50000.0);
    final montoController = TextEditingController(text: faltante.toStringAsFixed(2));
    final claveIdempotencia = "rec-dep-${DateTime.now().microsecondsSinceEpoch}";
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.add_card_rounded, color: AppColors.accent),
            SizedBox(width: 10),
            Expanded(child: Text("Depositar para completar recarga")),
          ],
        ),
        content: Form(
          key: formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Saldo actual: ${Formatters.formatearMoneda(account.saldoActual)}\nNecesitas ${Formatters.formatearMoneda(montoNecesario)} para esta recarga.",
                style: const TextStyle(fontSize: 13, height: 1.4),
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
                concepto: "Autodepósito rápido para recarga",
                claveIdempotencia: claveIdempotencia,
              );
              if (!mounted) return;
              if (ok) {
                await context.read<NotificationProvider>().agregarNotificacion(
                      titulo: "Autodepósito acreditado",
                      mensaje:
                          "Se acreditaron ${Formatters.formatearMoneda(montoDep)} para tu recarga.",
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

  Future<void> _abrirModalConfirmacionConPin() async {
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
            titulo: "Saldo insuficiente para recarga",
            mensaje:
                "Intentaste recargar ${Formatters.formatearMoneda(monto)} con saldo ${Formatters.formatearMoneda(account.saldoActual)}.",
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

    final auth = context.read<AuthProvider>();
    final correoActual = (auth.correoUsuario ?? auth.perfil?.correo ?? '').trim().toLowerCase();
    bool biometriaDisponibleParaUsuario = false;
    String etiquetaBiometria = "Rostro / Biometría";
    if (!kIsWeb && await BiometricService.estaDisponibleEnDispositivo()) {
      final creds = await StorageService.obtenerCredencialesBiometricas();
      if (creds != null && creds.correo.trim().toLowerCase() == correoActual) {
        biometriaDisponibleParaUsuario = true;
        etiquetaBiometria = await BiometricService.obtenerEtiquetaBiometria();
      }
    }
    if (!mounted) return;

    final pinController = TextEditingController();
    bool obscurePin = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final legendModal =
            (widget.producto.legend ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return GlassSheet(
              child: SingleChildScrollView(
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
                    "Confirmación de Recarga",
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
                  if (legendModal.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.info.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.info.withValues(alpha: 0.25)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 1),
                            child: Icon(Icons.info_outline_rounded, size: 17, color: AppColors.info),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              legendModal,
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.4,
                                color: AppColors.textSecondaryOf(ctx),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (biometriaDisponibleParaUsuario) ...[
                    OutlinedButton.icon(
                      onPressed: () async {
                        final res = await BiometricService.autenticar(
                          motivo: "Confirma tu $etiquetaBiometria para autorizar la recarga",
                        );
                        if (!ctx.mounted) return;
                        if (res.autenticado) {
                          final creds = await StorageService.obtenerCredencialesBiometricas();
                          if (!ctx.mounted) return;
                          if (creds != null) {
                            Navigator.of(ctx).pop();
                            _procesarRecarga(creds.password, monto);
                          }
                        } else if (res.mensajeError != null) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              backgroundColor: AppColors.danger,
                              content: Text(res.mensajeError!),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.face_rounded),
                      label: Text("Autorizar con $etiquetaBiometria"),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: Divider(color: AppColors.borderOf(ctx))),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            "o usa tu contraseña bancaria",
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondaryOf(ctx)),
                          ),
                        ),
                        Expanded(child: Divider(color: AppColors.borderOf(ctx))),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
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

                      Navigator.of(ctx).pop();
                      _procesarRecarga(pin, monto);
                    },
                    child: const Text("Autorizar Recarga"),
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

  void _procesarRecarga(String pin, double monto) async {
    final account = context.read<AccountProvider>();
    final payment = context.read<PaymentProvider>();
    final notif = context.read<NotificationProvider>();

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
      notif.agregarNotificacion(
        titulo: "Recarga exitosa (${widget.producto.servicio})",
        mensaje:
            "Recarga por ${Formatters.formatearMoneda(monto)} al ${_telefonoController.text.trim()} aprobada.",
        tipo: 'success',
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ReceiptScreen(
            comprobante: payment.ultimoComprobante!,
            legendFallback: widget.producto.legend,
          ),
        ),
      );
    } else {
      if (payment.ultimoComprobante != null && payment.ultimoComprobante!.esPendienteConciliacion) {
        notif.agregarNotificacion(
          titulo: "Recarga en conciliación",
          mensaje:
              "La recarga de ${widget.producto.servicio} (${Formatters.formatearMoneda(monto)}) quedó en verificación por timeout.",
          tipo: 'warning',
        );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ReceiptScreen(
              comprobante: payment.ultimoComprobante!,
              legendFallback: widget.producto.legend,
            ),
          ),
        );
      } else if (payment.ultimoFalloFueRed) {
        await NetworkRecoveryDialog.mostrar(
          context,
          numCuenta: account.cuentaSeleccionada!.numeroCuenta,
          idProducto: widget.producto.idProducto.toString(),
          referencia: _telefonoController.text.trim(),
          monto: monto,
          etiquetaOperacion: "tu recarga ${widget.producto.servicio}",
        );
      } else {
        await account.cargarCuentas();
        if (!mounted) return;
        final mensajeError = payment.errorMessage ?? "No se pudo realizar la recarga.";
        final esErrorGestoPago = mensajeError.toLowerCase().contains('gestopago');
        notif.agregarNotificacion(
          titulo: esErrorGestoPago
              ? "Error de GestoPago (${widget.producto.servicio})"
              : "Recarga no completada (${widget.producto.servicio})",
          mensaje: mensajeError,
          tipo: 'warning',
        );
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: AppColors.danger),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    esErrorGestoPago
                        ? "Error de GestoPago"
                        : "No se pudo completar la recarga",
                  ),
                ),
              ],
            ),
            content: Text(
              mensajeError,
              style: const TextStyle(fontSize: 13, height: 1.45),
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text("Entendido"),
              ),
            ],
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
    final accent = AppColors.accentOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);
    final leyendaServicio =
        (widget.producto.legend ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();

    return Scaffold(
      appBar: AppBar(
        title: Text("Recarga ${widget.producto.servicio}"),
        actions: const [ThemeToggleButton()],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22.0),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Resumen Carrier Glass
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

              // Tarjeta de Cuenta Glass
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
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.highlightOf(context)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              if (leyendaServicio.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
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
                          size: 18,
                          color: AppColors.info,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Información del servicio",
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              leyendaServicio,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.45,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
              ],

              // Campo de Número Celular (10 dígitos exactos)
              TextFormField(
                controller: _telefonoController,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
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
              Text(
                "Selecciona el importe:",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: textPrimary),
              ),
              const SizedBox(height: 10),

              if (widget.producto.tienePrecioFijo)
                GlassCard(
                  borderRadius: 14,
                  padding: const EdgeInsets.all(14),
                  borderColor: accent.withValues(alpha: 0.35),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Paquete Fijo:", style: TextStyle(fontWeight: FontWeight.w600, color: textPrimary)),
                      Text(
                        Formatters.formatearMoneda(widget.producto.precio),
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: accent),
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
                      selectedColor: accent,
                      backgroundColor: AppColors.surfaceVariantOf(context),
                      labelStyle: TextStyle(
                        color: isSelected
                            ? (isDark ? const Color(0xFF04111F) : Colors.white)
                            : textPrimary,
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
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: isDark ? const Color(0xFF04111F) : Colors.white,
                          strokeWidth: 2,
                        ),
                      )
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiqueta,
          style: TextStyle(
            fontSize: esTotal ? 15 : 13,
            color: esTotal ? AppColors.textPrimaryOf(context) : AppColors.textSecondaryOf(context),
            fontWeight: esTotal ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            valor,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: esTotal ? 18 : 14,
              fontWeight: FontWeight.bold,
              color: esTotal ? AppColors.accentOf(context) : AppColors.textPrimaryOf(context),
            ),
          ),
        ),
      ],
    );
  }
}
