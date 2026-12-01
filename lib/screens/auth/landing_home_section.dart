import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/glass_widgets.dart';

/// Página principal de presentación ("Inicio") con jerarquía visual fintech,
/// arquitectura responsiva para Web/Escritorio/Móvil y CTAs claros de conversión.
class LandingHomeSection extends StatelessWidget {
  final VoidCallback onIniciarSesion;
  final VoidCallback onCrearCuenta;
  final VoidCallback onVerServicios;
  final VoidCallback onVerSeguridad;

  const LandingHomeSection({
    super.key,
    required this.onIniciarSesion,
    required this.onCrearCuenta,
    required this.onVerServicios,
    required this.onVerSeguridad,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accentOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 960),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final esAncho = constraints.maxWidth >= 780;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Hero Section (Above the fold)
              GlassCard(
                borderRadius: 28,
                padding: EdgeInsets.all(esAncho ? 34 : 22),
                child: esAncho
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            flex: 6,
                            child: _HeroCopy(esAncho: true, onIniciarSesion: onIniciarSesion, onCrearCuenta: onCrearCuenta),
                          ),
                          const SizedBox(width: 28),
                          const Expanded(
                            flex: 5,
                            child: _FintechCardShowcase(),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _HeroCopy(esAncho: false, onIniciarSesion: onIniciarSesion, onCrearCuenta: onCrearCuenta),
                          const SizedBox(height: 24),
                          const _FintechCardShowcase(),
                        ],
                      ),
              ),
              const SizedBox(height: 18),

              // 2. Indicadores clave de confianza
              LayoutBuilder(
                builder: (context, kpiConstraints) {
                  final anchoItem = kpiConstraints.maxWidth >= 720
                      ? (kpiConstraints.maxWidth - 36) / 4
                      : kpiConstraints.maxWidth >= 420
                          ? (kpiConstraints.maxWidth - 12) / 2
                          : kpiConstraints.maxWidth;

                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _MetricTile(
                        width: anchoItem,
                        valor: "50+",
                        etiqueta: "Servicios y recargas GestoPago",
                        icono: Icons.grid_view_rounded,
                      ),
                      _MetricTile(
                        width: anchoItem,
                        valor: "2FA",
                        etiqueta: "App Autenticadora o Correo",
                        icono: Icons.phonelink_lock_rounded,
                      ),
                      _MetricTile(
                        width: anchoItem,
                        valor: "100%",
                        etiqueta: "Reembolso automático ante rechazo",
                        icono: Icons.verified_user_outlined,
                      ),
                      _MetricTile(
                        width: anchoItem,
                        valor: "Web + App",
                        etiqueta: "PWA y móvil con biometría facial",
                        icono: Icons.face_rounded,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),

              // 3. Flujo guiado en 3 pasos ("¿Cómo funciona?")
              GlassCard(
                borderRadius: 24,
                padding: EdgeInsets.all(esAncho ? 28 : 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.route_rounded, color: accent, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Cómo empezar en 3 simples pasos",
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Diseñada para que abras tu cuenta y operes en minutos sin complicaciones.",
                      style: TextStyle(fontSize: 13, color: textSecondary),
                    ),
                    const SizedBox(height: 18),
                    LayoutBuilder(
                      builder: (context, stepConstraints) {
                        final anchoPaso = stepConstraints.maxWidth >= 680
                            ? (stepConstraints.maxWidth - 24) / 3
                            : stepConstraints.maxWidth;

                        return Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            _StepCard(
                              width: anchoPaso,
                              numero: "01",
                              titulo: "Crea tu cuenta",
                              descripcion:
                                  "Registro guiado con validación en vivo y cuenta bancaria con CLABE inmediata.",
                            ),
                            _StepCard(
                              width: anchoPaso,
                              numero: "02",
                              titulo: "Protege tu acceso",
                              descripcion:
                                  "Elige en tu sesión 2FA (App o Correo) y activa acceso con rostro en móvil.",
                            ),
                            _StepCard(
                              width: anchoPaso,
                              numero: "03",
                              titulo: "Paga al instante",
                              descripcion:
                                  "Realiza pagos o recargas vía GestoPago y recibe tu ticket digital por correo.",
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 4. Capacidades principales de la plataforma
              LayoutBuilder(
                builder: (context, capConstraints) {
                  final anchoCap = capConstraints.maxWidth >= 660
                      ? (capConstraints.maxWidth - 14) / 2
                      : capConstraints.maxWidth;

                  return Wrap(
                    spacing: 14,
                    runSpacing: 14,
                    children: [
                      _CapabilityCard(
                        width: anchoCap,
                        icono: Icons.receipt_long_rounded,
                        titulo: "Catálogo Real de GestoPago",
                        descripcion:
                            "Consulta paquetes de telefonía y recibos de servicios con logotipos oficiales almacenados en base de datos.",
                        accionTexto: "Explorar servicios",
                        onAccion: onVerServicios,
                      ),
                      _CapabilityCard(
                        width: anchoCap,
                        icono: Icons.shield_outlined,
                        titulo: "Seguridad Bancaria Multicapa",
                        descripcion:
                            "Sesión única controlada, protección contra SQLi/XSS, 2FA configurable y verificación facial nativa en dispositivos móviles.",
                        accionTexto: "Ver seguridad",
                        onAccion: onVerSeguridad,
                      ),
                      _CapabilityCard(
                        width: anchoCap,
                        icono: Icons.mark_email_read_outlined,
                        titulo: "Tickets Digitales al Correo",
                        descripcion:
                            "Cada compra aprobada genera un comprobante detallado con código UPC y Folio GestoPago directo a tu correo.",
                      ),
                      _CapabilityCard(
                        width: anchoCap,
                        icono: Icons.currency_exchange_rounded,
                        titulo: "Conciliación y Respaldo",
                        descripcion:
                            "Si un proveedor rechaza una operación, tu saldo se reembolsa al instante. Si hay timeout, entra a verificación segura.",
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),

              // 5. Llamado final a la acción (CTA Banner)
              GlassCard(
                borderRadius: 24,
                padding: EdgeInsets.all(esAncho ? 28 : 20),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "¿Listo para operar con Banca Digital?",
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Ingresa con tu cuenta existente o crea una nueva en menos de 3 minutos.",
                            style: TextStyle(fontSize: 13, color: textSecondary),
                          ),
                        ],
                      ),
                    ),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ElevatedButton.icon(
                          onPressed: onIniciarSesion,
                          icon: const Icon(Icons.login_rounded),
                          label: const Text("Iniciar Sesión"),
                        ),
                        OutlinedButton.icon(
                          onPressed: onCrearCuenta,
                          icon: const Icon(Icons.person_add_alt_1_rounded),
                          label: const Text("Crear Cuenta"),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HeroCopy extends StatelessWidget {
  final bool esAncho;
  final VoidCallback onIniciarSesion;
  final VoidCallback onCrearCuenta;

  const _HeroCopy({
    required this.esAncho,
    required this.onIniciarSesion,
    required this.onCrearCuenta,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accentOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: accent.withValues(alpha: 0.30)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.verified_rounded, size: 15, color: accent),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  "Banca Digital · Integración GestoPago",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          "Tu banca digital y pagos de servicios en un solo lugar",
          style: TextStyle(
            fontSize: esAncho ? 32 : 25,
            fontWeight: FontWeight.w800,
            height: 1.15,
            letterSpacing: -0.6,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          "Administra tu cuenta con CLABE propia, realiza recargas telefónicas y paga tus servicios al instante con tickets digitales enviados a tu correo y seguridad biométrica.",
          style: TextStyle(
            fontSize: 14.5,
            height: 1.5,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            ElevatedButton.icon(
              onPressed: onIniciarSesion,
              icon: const Icon(Icons.login_rounded),
              label: const Text("Iniciar Sesión"),
            ),
            OutlinedButton.icon(
              onPressed: onCrearCuenta,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text("Abrir Cuenta Gratis"),
            ),
          ],
        ),
      ],
    );
  }
}

class _FintechCardShowcase extends StatelessWidget {
  const _FintechCardShowcase();

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final borderColor = AppColors.borderOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xFF0A2A4A), const Color(0xFF0057B8), const Color(0xFF00B894)]
                  : [const Color(0xFF0A2540), const Color(0xFF0F4C81), const Color(0xFF00A88F)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0A2540).withValues(alpha: 0.28),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Flexible(
                    child: Text(
                      "BANCA DIGITAL",
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.contactless_rounded,
                    color: Colors.white.withValues(alpha: 0.90),
                    size: 24,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                "Cuenta Bancaria · CLABE MX",
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontSize: 11.5,
                ),
              ),
              const SizedBox(height: 4),
              const FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  "••••  ••••  ••••  4829",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.6,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Flexible(
                    child: Text(
                      "Operación 24/7",
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      "Activa",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariantOf(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Pagos GestoPago con ticket digital al correo",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final double width;
  final String valor;
  final String etiqueta;
  final IconData icono;

  const _MetricTile({
    required this.width,
    required this.valor,
    required this.etiqueta,
    required this.icono,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accentOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);

    return SizedBox(
      width: width,
      child: GlassCard(
        borderRadius: 18,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icono, color: accent, size: 22),
            const SizedBox(height: 10),
            Text(
              valor,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              etiqueta,
              style: TextStyle(fontSize: 12, color: textSecondary, height: 1.3),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  final double width;
  final String numero;
  final String titulo;
  final String descripcion;

  const _StepCard({
    required this.width,
    required this.numero,
    required this.titulo,
    required this.descripcion,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accentOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);
    final borderColor = AppColors.borderOf(context);

    return Container(
      width: width,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariantOf(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              "PASO $numero",
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: accent,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            titulo,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            descripcion,
            style: TextStyle(fontSize: 12.5, color: textSecondary, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _CapabilityCard extends StatelessWidget {
  final double width;
  final IconData icono;
  final String titulo;
  final String descripcion;
  final String? accionTexto;
  final VoidCallback? onAccion;

  const _CapabilityCard({
    required this.width,
    required this.icono,
    required this.titulo,
    required this.descripcion,
    this.accionTexto,
    this.onAccion,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accentOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);

    return SizedBox(
      width: width,
      child: GlassCard(
        borderRadius: 20,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icono, color: accent, size: 22),
            ),
            const SizedBox(height: 12),
            Text(
              titulo,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              descripcion,
              style: TextStyle(fontSize: 13, color: textSecondary, height: 1.45),
            ),
            if (accionTexto != null && onAccion != null) ...[
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: onAccion,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: Icon(Icons.arrow_forward_rounded, size: 16, color: accent),
                label: Text(
                  accionTexto!,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: accent,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
