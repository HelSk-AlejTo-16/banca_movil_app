import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/glass_widgets.dart';
import '../../providers/notification_provider.dart';

class NotificationsScreen extends StatelessWidget {
  final int initialTab;

  const NotificationsScreen({super.key, this.initialTab = 0});

  @override
  Widget build(BuildContext context) {
    final notif = context.watch<NotificationProvider>();

    return DefaultTabController(
      length: 2,
      initialIndex: initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Notificaciones y Errores"),
          actions: [
            IconButton(
              tooltip: "Marcar todas como leídas",
              icon: const Icon(Icons.done_all_rounded),
              onPressed: notif.noLeidas > 0 ? () => notif.marcarTodasLeidas() : null,
            ),
            const ThemeToggleButton(),
          ],
          bottom: TabBar(
            labelColor: AppColors.textPrimaryOf(context),
            unselectedLabelColor: AppColors.textSecondaryOf(context),
            indicatorColor: AppColors.accentOf(context),
            tabs: [
              Tab(text: "Notificaciones (${notif.notificaciones.length})"),
              Tab(text: "Errores (${notif.errores.length})"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Pestaña 1: Notificaciones
            Column(
              children: [
                if (notif.notificaciones.isNotEmpty)
                  GlassSurfaceBar(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          notif.noLeidas > 0
                              ? "${notif.noLeidas} sin leer"
                              : "Todas leídas",
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondaryOf(context),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => notif.limpiarNotificaciones(),
                          icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                          label: const Text("Limpiar"),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: notif.notificaciones.isEmpty
                      ? _EmptyPlaceholder(
                          icon: Icons.notifications_none_rounded,
                          title: "Sin notificaciones por ahora",
                          subtitle:
                              "Aquí verás avisos de tus pagos, recargas, actualizaciones de saldo desde base de datos y alertas.",
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: notif.notificaciones.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (ctx, i) {
                            final item = notif.notificaciones[i];
                            final color = _colorDeTipo(item.tipo);
                            return GlassCard(
                              borderRadius: 16,
                              padding: const EdgeInsets.all(14),
                              borderColor: item.leida
                                  ? null
                                  : color.withValues(alpha: 0.45),
                              onTap: () => notif.marcarLeida(item.id),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(_iconoDeTipo(item.tipo), color: color, size: 22),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.titulo,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                  color: AppColors.textPrimaryOf(context),
                                                ),
                                              ),
                                            ),
                                            if (!item.leida)
                                              Container(
                                                width: 8,
                                                height: 8,
                                                decoration: BoxDecoration(
                                                  color: color,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          item.mensaje,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.textSecondaryOf(context),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          Formatters.formatearFecha(item.fecha.toIso8601String()),
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textMutedOf(context),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),

            // Pestaña 2: Historial de Errores
            Column(
              children: [
                if (notif.errores.isNotEmpty)
                  GlassSurfaceBar(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "${notif.errores.length} eventos registrados",
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondaryOf(context),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => notif.limpiarErrores(),
                          icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                          label: const Text("Limpiar bitácora"),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: notif.errores.isEmpty
                      ? _EmptyPlaceholder(
                          icon: Icons.verified_user_outlined,
                          title: "Sin errores registrados",
                          subtitle:
                              "Si alguna petición de red, pago o catálogo llega a fallar, se guardará aquí para su diagnóstico.",
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: notif.errores.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (ctx, i) {
                            final err = notif.errores[i];
                            return GlassCard(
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
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceVariantOf(context),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        "${err.origen} • ${err.detalleTecnico}",
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontFamily: 'monospace',
                                          color: AppColors.textSecondaryOf(context),
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 6),
                                  Text(
                                    Formatters.formatearFecha(err.fecha.toIso8601String()),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMutedOf(context),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Color _colorDeTipo(String tipo) {
    switch (tipo) {
      case 'success':
        return AppColors.success;
      case 'warning':
        return AppColors.warning;
      case 'error':
        return AppColors.danger;
      default:
        return AppColors.info;
    }
  }

  static IconData _iconoDeTipo(String tipo) {
    switch (tipo) {
      case 'success':
        return Icons.check_circle_rounded;
      case 'warning':
        return Icons.warning_amber_rounded;
      case 'error':
        return Icons.error_outline_rounded;
      default:
        return Icons.notifications_active_rounded;
    }
  }
}

class _EmptyPlaceholder extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyPlaceholder({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariantOf(context),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.borderOf(context)),
              ),
              child: Icon(icon, size: 42, color: AppColors.textSecondaryOf(context)),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimaryOf(context),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondaryOf(context)),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
