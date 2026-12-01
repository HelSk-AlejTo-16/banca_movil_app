import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/input_security_validator.dart';
import '../../core/widgets/glass_widgets.dart';
import '../../models/admin_models.dart';
import '../../providers/admin_provider.dart';
import '../../providers/notification_provider.dart';

class AdminUserDetailScreen extends StatefulWidget {
  final AdminUsuarioItem usuarioInicial;

  const AdminUserDetailScreen({
    super.key,
    required this.usuarioInicial,
  });

  @override
  State<AdminUserDetailScreen> createState() => _AdminUserDetailScreenState();
}

class _AdminUserDetailScreenState extends State<AdminUserDetailScreen> {
  late AdminUsuarioItem _usuarioActual;

  @override
  void initState() {
    super.initState();
    _usuarioActual = widget.usuarioInicial;
  }

  AdminUsuarioItem _resolverUsuario(AdminProvider admin) {
    for (final item in admin.usuarios) {
      if (item.idCliente == _usuarioActual.idCliente) {
        return item;
      }
    }
    return _usuarioActual;
  }

  Future<bool> _confirmarAccion(
    String titulo,
    String mensaje, {
    bool destructiva = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titulo),
        content: Text(mensaje),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            style: destructiva
                ? ElevatedButton.styleFrom(
                    backgroundColor: AppColors.danger,
                    foregroundColor: Colors.white,
                  )
                : null,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text("Confirmar"),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _cambiarEstado(AdminUsuarioItem user, bool nuevoEstado) async {
    final okConfirm = await _confirmarAccion(
      nuevoEstado ? "Reactivar Usuario" : "Desactivar Usuario",
      nuevoEstado
          ? "¿Deseas reactivar la cuenta de ${user.nombreCompleto}?"
          : "¿Deseas desactivar a ${user.nombreCompleto}? Se cerrará su sesión activa inmediatamente.",
      destructiva: !nuevoEstado,
    );
    if (!okConfirm || !mounted) return;

    final admin = context.read<AdminProvider>();
    final updated = await admin.cambiarEstado(user.idCliente, nuevoEstado);
    if (!mounted) return;

    if (updated != null) {
      setState(() => _usuarioActual = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          content: Text(
            nuevoEstado
                ? "Usuario activado correctamente."
                : "Usuario desactivado correctamente.",
          ),
        ),
      );
    } else if (admin.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(admin.errorMessage!),
        ),
      );
    }
  }

  Future<void> _cambiarRol(AdminUsuarioItem user, String nuevoRol) async {
    if (nuevoRol == user.rol) return;
    final okConfirm = await _confirmarAccion(
      "Cambiar Rol",
      "¿Cambiar el rol de ${user.nombreCompleto} a $nuevoRol?",
    );
    if (!okConfirm || !mounted) return;

    final admin = context.read<AdminProvider>();
    final updated = await admin.cambiarRol(user.idCliente, nuevoRol);
    if (!mounted) return;

    if (updated != null) {
      setState(() => _usuarioActual = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          content: Text("Rol actualizado a $nuevoRol."),
        ),
      );
    } else if (admin.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(admin.errorMessage!),
        ),
      );
    }
  }

  Future<void> _desbloquear(AdminUsuarioItem user) async {
    final admin = context.read<AdminProvider>();
    final updated = await admin.desbloquearUsuario(user.idCliente);
    if (!mounted) return;

    if (updated != null) {
      setState(() => _usuarioActual = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.success,
          content: Text("Usuario desbloqueado correctamente."),
        ),
      );
    } else if (admin.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(admin.errorMessage!),
        ),
      );
    }
  }

  Future<void> _forzarCierreSesion(AdminUsuarioItem user) async {
    final okConfirm = await _confirmarAccion(
      "Cerrar Sesión Activa",
      "Se expulsará la sesión activa de ${user.nombreCompleto} (${user.plataformaActiva ?? 'N/D'}).",
      destructiva: true,
    );
    if (!okConfirm || !mounted) return;

    final admin = context.read<AdminProvider>();
    final updated = await admin.forzarCierreSesion(user.idCliente);
    if (!mounted) return;

    if (updated != null) {
      setState(() => _usuarioActual = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.success,
          content: Text("Sesión del usuario cerrada correctamente."),
        ),
      );
    } else if (admin.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(admin.errorMessage!),
        ),
      );
    }
  }

  Future<void> _reiniciarTotp(AdminUsuarioItem user) async {
    final okConfirm = await _confirmarAccion(
      "Reiniciar App Autenticadora",
      "Se desvinculará la app de autenticación de ${user.nombreCompleto} y se cerrará su sesión activa para que configure un nuevo QR al iniciar sesión.",
      destructiva: true,
    );
    if (!okConfirm || !mounted) return;

    final admin = context.read<AdminProvider>();
    final updated = await admin.reiniciarTotp(user.idCliente);
    if (!mounted) return;

    if (updated != null) {
      setState(() => _usuarioActual = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.success,
          content: Text("App autenticadora reiniciada correctamente."),
        ),
      );
    } else if (admin.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(admin.errorMessage!),
        ),
      );
    }
  }

  void _abrirDialogoAbono(AdminUsuarioItem user, AdminCuentaResumen cuenta) {
    final montoController = TextEditingController();
    final conceptoController = TextEditingController(text: "Abono administrativo");
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Abonar Saldo a Cuenta"),
        content: Form(
          key: formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Cuenta: ${cuenta.numeroCuenta}",
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              Text(
                "Saldo actual: ${Formatters.formatearMoneda(cuenta.saldo)}",
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondaryOf(ctx),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: montoController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: InputSecurityValidator.montoDecimalFormatters,
                decoration: const InputDecoration(
                  labelText: "Monto a abonar (MXN)",
                  prefixText: r"$ ",
                  border: OutlineInputBorder(),
                ),
                validator: (val) =>
                    InputSecurityValidator.validarMontoSeguro(val),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: conceptoController,
                maxLength: 100,
                inputFormatters:
                    InputSecurityValidator.textoSeguroFormatters(100),
                decoration: const InputDecoration(
                  labelText: "Concepto",
                  border: OutlineInputBorder(),
                ),
                validator: (val) => InputSecurityValidator.validarTextoSeguro(
                  val,
                  "El concepto",
                  min: 2,
                  max: 100,
                  obligatorio: false,
                ),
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
              final monto = double.parse(montoController.text.trim());
              final concepto = conceptoController.text.trim();
              Navigator.of(ctx).pop();

              final admin = context.read<AdminProvider>();
              final notif = context.read<NotificationProvider>();
              final ok = await admin.abonarSaldoACuenta(
                idCliente: user.idCliente,
                numeroCuenta: cuenta.numeroCuenta,
                monto: monto,
                concepto: concepto,
              );
              if (!mounted) return;

              if (ok) {
                await notif.agregarNotificacion(
                  titulo: "Abono administrativo aplicado",
                  mensaje:
                      "Abonaste ${Formatters.formatearMoneda(monto)} a ${user.nombreCompleto} (${Formatters.enmascararCuenta(cuenta.numeroCuenta)}).",
                  tipo: 'success',
                );
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: AppColors.success,
                    content: Text(
                      "Abono de ${Formatters.formatearMoneda(monto)} realizado con éxito.",
                    ),
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: AppColors.danger,
                    content: Text(
                      admin.errorMessage ?? "No se pudo realizar el abono.",
                    ),
                  ),
                );
              }
            },
            icon: const Icon(Icons.add_card_rounded, size: 18),
            label: const Text("Abonar"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final user = _resolverUsuario(admin);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Detalle de Usuario"),
        actions: const [ThemeToggleButton()],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (admin.isActionLoading)
                  const LinearProgressIndicator(minHeight: 3),

                // Perfil general del usuario
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: AppColors.accentOf(context)
                                .withValues(alpha: 0.16),
                            child: Text(
                              user.nombreCompleto.isNotEmpty
                                  ? user.nombreCompleto[0].toUpperCase()
                                  : 'U',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppColors.accentOf(context),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.nombreCompleto,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  user.correo,
                                  style: TextStyle(
                                    color: AppColors.textSecondaryOf(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Chip(
                            label: Text(
                              user.activo ? "Activo" : "Inactivo",
                              style: TextStyle(
                                color: user.activo
                                    ? AppColors.incomeColorOf(context)
                                    : AppColors.danger,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      _InfoLine(label: "CURP", value: user.curp),
                      _InfoLine(label: "RFC", value: user.rfc),
                      _InfoLine(
                        label: "Teléfono móvil",
                        value: user.telefonoMovil ?? "Sin registrar",
                      ),
                      _InfoLine(
                        label: "Fecha de registro",
                        value: Formatters.formatearFecha(user.creadoEn),
                      ),
                      _InfoLine(
                        label: "Estado de bloqueo",
                        value: user.bloqueado
                            ? "Bloqueado (${user.intentosFallidos} intentos)"
                            : "Sin bloqueo (${user.intentosFallidos} intentos)",
                      ),
                      _InfoLine(
                        label: "Sesión activa",
                        value: user.plataformaActiva ?? "Ninguna",
                      ),
                      _InfoLine(
                        label: "App autenticadora",
                        value: user.totpHabilitado
                            ? "Vinculada (TOTP)"
                            : "Pendiente de vincular",
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Acciones Administrativas
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Acciones Administrativas",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text("Cuenta habilitada"),
                        subtitle: Text(
                          user.activo
                              ? "El usuario puede iniciar sesión y operar."
                              : "Cuenta suspendida administrativamente.",
                        ),
                        value: user.activo,
                        onChanged: admin.isActionLoading
                            ? null
                            : (val) => _cambiarEstado(user, val),
                      ),
                      const Divider(height: 20),
                      Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Rol del usuario",
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  "Define si accede al panel de administración",
                                  style: TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          DropdownButton<String>(
                            value: user.esAdmin ? 'ROLE_ADMIN' : 'ROLE_USER',
                            items: const [
                              DropdownMenuItem(
                                value: 'ROLE_USER',
                                child: Text("ROLE_USER"),
                              ),
                              DropdownMenuItem(
                                value: 'ROLE_ADMIN',
                                child: Text("ROLE_ADMIN"),
                              ),
                            ],
                            onChanged: admin.isActionLoading
                                ? null
                                : (val) {
                                    if (val != null) _cambiarRol(user, val);
                                  },
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          OutlinedButton.icon(
                            onPressed: (admin.isActionLoading ||
                                    (!user.bloqueado &&
                                        user.intentosFallidos == 0))
                                ? null
                                : () => _desbloquear(user),
                            icon: const Icon(Icons.lock_open_rounded),
                            label: const Text("Desbloquear cuenta"),
                          ),
                          OutlinedButton.icon(
                            onPressed: (admin.isActionLoading ||
                                    user.plataformaActiva == null)
                                ? null
                                : () => _forzarCierreSesion(user),
                            icon: const Icon(Icons.logout_rounded),
                            label: const Text("Cerrar sesión activa"),
                          ),
                          OutlinedButton.icon(
                            onPressed: admin.isActionLoading
                                ? null
                                : () => _reiniciarTotp(user),
                            icon: const Icon(Icons.phonelink_erase_rounded),
                            label: const Text("Reiniciar App Autenticadora"),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Cuentas bancarias y abono administrativo
                Text(
                  "Cuentas Bancarias (${user.cuentas.length})",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 10),
                if (user.cuentas.isEmpty)
                  const GlassCard(
                    child: Text("Este cliente aún no tiene cuentas bancarias."),
                  )
                else
                  ...user.cuentas.map(
                    (cuenta) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          "Cta: ${cuenta.numeroCuenta}",
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        icon: const Icon(Icons.copy_rounded, size: 16),
                                        onPressed: () {
                                          Clipboard.setData(
                                            ClipboardData(text: cuenta.numeroCuenta),
                                          );
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              content: Text("Cuenta copiada"),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  Formatters.formatearMoneda(cuenta.saldo),
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.incomeColorOf(context),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              "CLABE: ${cuenta.clabe}",
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondaryOf(context),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: ElevatedButton.icon(
                                onPressed: admin.isActionLoading
                                    ? null
                                    : () => _abrirDialogoAbono(user, cuenta),
                                icon: const Icon(Icons.add_card_rounded, size: 18),
                                label: const Text("Abonar saldo"),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;

  const _InfoLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondaryOf(context),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
