import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../models/payment_models.dart';
import '../constants/app_colors.dart';
import '../utils/formatters.dart';
import 'glass_widgets.dart';

/// Tarjeta Glassmorphism con gráficos nativos de Ingresos vs. Egresos y movimientos recientes.
class FinancialChartsCard extends StatefulWidget {
  final double saldoActual;
  final List<PagoResponse> historialExitoso;
  final double? ingresoMensualPerfil;
  final bool ocultarMontos;
  final bool compacto;

  const FinancialChartsCard({
    super.key,
    required this.saldoActual,
    required this.historialExitoso,
    this.ingresoMensualPerfil,
    this.ocultarMontos = false,
    this.compacto = false,
  });

  @override
  State<FinancialChartsCard> createState() => _FinancialChartsCardState();
}

class _FinancialChartsCardState extends State<FinancialChartsCard> {
  int _vistaActiva = 0; // 0 = Balance Donut, 1 = Barras Comparativas / Flujo

  bool _esRecarga(PagoResponse item) {
    final texto = '${item.nombreServicio} ${item.nombreProducto}'.toLowerCase();
    return texto.contains('recarga') ||
        texto.contains('tiempo aire') ||
        texto.contains('telcel') ||
        texto.contains('movistar') ||
        texto.contains('at&t') ||
        texto.contains('att') ||
        texto.contains('unefon') ||
        texto.contains('bait') ||
        texto.contains('virgin');
  }

  String _formatoCortoMoneda(double monto) {
    if (widget.ocultarMontos) return r'$ •••';
    if (monto >= 1000) {
      return '\$${(monto / 1000).toStringAsFixed(1)}k';
    }
    return '\$${monto.toStringAsFixed(0)}';
  }

  String _acortarEtiqueta(String raw) {
    final limpio = raw.trim();
    if (limpio.isEmpty) return 'Pago';
    final primera = limpio.split(' ').first;
    return primera.length > 8 ? '${primera.substring(0, 7)}.' : primera;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);
    final colorIngreso = AppColors.incomeColorOf(context);
    final colorEgreso = AppColors.expenseColorOf(context);
    final colorServicios = AppColors.accentOf(context);
    final colorRecargas = isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);

    double egresosRecargas = 0.0;
    double egresosServicios = 0.0;
    for (final item in widget.historialExitoso) {
      if (_esRecarga(item)) {
        egresosRecargas += item.monto;
      } else {
        egresosServicios += item.monto;
      }
    }

    final totalEgresos = egresosRecargas + egresosServicios;
    final saldo = widget.saldoActual < 0 ? 0.0 : widget.saldoActual;
    final totalIngresos = saldo + totalEgresos;

    final pctDisponible = totalIngresos > 0 ? (saldo / totalIngresos).clamp(0.0, 1.0) : 0.0;
    final pctServicios =
        totalIngresos > 0 ? (egresosServicios / totalIngresos).clamp(0.0, 1.0) : 0.0;
    final pctRecargas =
        totalIngresos > 0 ? (egresosRecargas / totalIngresos).clamp(0.0, 1.0) : 0.0;

    return GlassCard(
      borderRadius: 22,
      padding: EdgeInsets.all(widget.compacto ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Título y selector de gráfico
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 10,
            spacing: 10,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colorServicios.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.pie_chart_rounded, color: colorServicios, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    "Resumen Ingresos y Egresos",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariantOf(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderOf(context)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _TabGraficoBtn(
                      etiqueta: "Dona",
                      icono: Icons.donut_large_rounded,
                      activo: _vistaActiva == 0,
                      onTap: () => setState(() => _vistaActiva = 0),
                    ),
                    _TabGraficoBtn(
                      etiqueta: "Barras",
                      icono: Icons.bar_chart_rounded,
                      activo: _vistaActiva == 1,
                      onTap: () => setState(() => _vistaActiva = 1),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Tarjetas KPI Ingresos vs Egresos
          Row(
            children: [
              Expanded(
                child: _KpiResumenTile(
                  etiqueta: "Ingresos (Cuenta)",
                  monto: widget.ocultarMontos
                      ? r"$ •••••"
                      : Formatters.formatearMoneda(totalIngresos),
                  icono: Icons.arrow_upward_rounded,
                  color: colorIngreso,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _KpiResumenTile(
                  etiqueta: "Egresos (${widget.historialExitoso.length})",
                  monto: widget.ocultarMontos
                      ? r"$ •••••"
                      : Formatters.formatearMoneda(totalEgresos),
                  icono: Icons.arrow_downward_rounded,
                  color: colorEgreso,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          if (_vistaActiva == 0)
            LayoutBuilder(
              builder: (context, constraints) {
                final esAncho = constraints.maxWidth >= 460;
                final donut = SizedBox(
                  width: 136,
                  height: 136,
                  child: CustomPaint(
                    painter: _DonutChartPainter(
                      segmentos: [
                        _SegmentoDonut(valor: saldo, color: colorIngreso),
                        _SegmentoDonut(valor: egresosServicios, color: colorServicios),
                        _SegmentoDonut(valor: egresosRecargas, color: colorRecargas),
                      ],
                      trackColor: AppColors.borderOf(context),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            "${(pctDisponible * 100).round()}%",
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: textPrimary,
                            ),
                          ),
                          Text(
                            "Disponible",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );

                final leyenda = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _LeyendaBarraItem(
                      titulo: "Saldo disponible",
                      monto: widget.ocultarMontos
                          ? r"$ ••••"
                          : Formatters.formatearMoneda(saldo),
                      porcentaje: pctDisponible,
                      color: colorIngreso,
                    ),
                    const SizedBox(height: 10),
                    _LeyendaBarraItem(
                      titulo: "Pago de servicios",
                      monto: widget.ocultarMontos
                          ? r"$ ••••"
                          : Formatters.formatearMoneda(egresosServicios),
                      porcentaje: pctServicios,
                      color: colorServicios,
                    ),
                    const SizedBox(height: 10),
                    _LeyendaBarraItem(
                      titulo: "Recargas telefónicas",
                      monto: widget.ocultarMontos
                          ? r"$ ••••"
                          : Formatters.formatearMoneda(egresosRecargas),
                      porcentaje: pctRecargas,
                      color: colorRecargas,
                    ),
                  ],
                );

                if (esAncho) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      donut,
                      const SizedBox(width: 22),
                      Expanded(child: leyenda),
                    ],
                  );
                }

                return Column(
                  children: [
                    Center(child: donut),
                    const SizedBox(height: 18),
                    leyenda,
                  ],
                );
              },
            )
          else
            _BarChartPanel(
              barras: [
                _BarraDato(
                  etiqueta: "Ingresos",
                  valor: totalIngresos,
                  etiquetaMonto: _formatoCortoMoneda(totalIngresos),
                  color: colorIngreso,
                ),
                _BarraDato(
                  etiqueta: "Saldo",
                  valor: saldo,
                  etiquetaMonto: _formatoCortoMoneda(saldo),
                  color: colorServicios.withValues(alpha: 0.78),
                ),
                _BarraDato(
                  etiqueta: "Servicios",
                  valor: egresosServicios,
                  etiquetaMonto: _formatoCortoMoneda(egresosServicios),
                  color: colorServicios,
                ),
                _BarraDato(
                  etiqueta: "Recargas",
                  valor: egresosRecargas,
                  etiquetaMonto: _formatoCortoMoneda(egresosRecargas),
                  color: colorRecargas,
                ),
                ...widget.historialExitoso.take(3).map(
                      (op) => _BarraDato(
                        etiqueta: _acortarEtiqueta(op.nombreServicio),
                        valor: op.monto,
                        etiquetaMonto: _formatoCortoMoneda(op.monto),
                        color: colorEgreso,
                      ),
                    ),
              ],
            ),

          if (widget.ingresoMensualPerfil != null && widget.ingresoMensualPerfil! > 0) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariantOf(context),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderOf(context)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Ingreso mensual declarado",
                    style: TextStyle(fontSize: 12, color: textSecondary),
                  ),
                  Text(
                    widget.ocultarMontos
                        ? r"$ •••••"
                        : Formatters.formatearMoneda(widget.ingresoMensualPerfil!),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TabGraficoBtn extends StatelessWidget {
  final String etiqueta;
  final IconData icono;
  final bool activo;
  final VoidCallback onTap;

  const _TabGraficoBtn({
    required this.etiqueta,
    required this.icono,
    required this.activo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accentOf(context);
    final isDark = AppColors.isDark(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: activo ? accent : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icono,
              size: 14,
              color: activo
                  ? (isDark ? const Color(0xFF04111F) : Colors.white)
                  : AppColors.textSecondaryOf(context),
            ),
            const SizedBox(width: 4),
            Text(
              etiqueta,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: activo
                    ? (isDark ? const Color(0xFF04111F) : Colors.white)
                    : AppColors.textSecondaryOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiResumenTile extends StatelessWidget {
  final String etiqueta;
  final String monto;
  final IconData icono;
  final Color color;

  const _KpiResumenTile({
    required this.etiqueta,
    required this.monto,
    required this.icono,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariantOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(icono, size: 16, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  etiqueta,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondaryOf(context),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  monto,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LeyendaBarraItem extends StatelessWidget {
  final String titulo;
  final String monto;
  final double porcentaje;
  final Color color;

  const _LeyendaBarraItem({
    required this.titulo,
    required this.monto,
    required this.porcentaje,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final pctTexto = '${(porcentaje * 100).round()}%';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                titulo,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimaryOf(context),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '$monto ($pctTexto)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondaryOf(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: porcentaje,
            minHeight: 7,
            backgroundColor: AppColors.borderOf(context).withValues(alpha: 0.35),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _SegmentoDonut {
  final double valor;
  final Color color;

  const _SegmentoDonut({required this.valor, required this.color});
}

class _DonutChartPainter extends CustomPainter {
  final List<_SegmentoDonut> segmentos;
  final Color trackColor;

  const _DonutChartPainter({
    required this.segmentos,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centro = Offset(size.width / 2, size.height / 2);
    final radio = math.min(size.width, size.height) / 2 - 12;
    const grosor = 16.0;
    final rect = Rect.fromCircle(center: centro, radius: radio);

    final trackPaint = Paint()
      ..color = trackColor.withValues(alpha: 0.30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor;
    canvas.drawCircle(centro, radio, trackPaint);

    final total = segmentos.fold<double>(0.0, (acc, s) => acc + (s.valor > 0 ? s.valor : 0.0));
    if (total <= 0) return;

    double anguloInicio = -math.pi / 2;
    final activos = segmentos.where((s) => s.valor > 0).toList();
    final espacio = activos.length > 1 ? 0.05 : 0.0;

    for (final seg in activos) {
      final barrido = (seg.valor / total) * (2 * math.pi) - espacio;
      if (barrido <= 0) continue;

      final paint = Paint()
        ..color = seg.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = grosor
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(rect, anguloInicio + espacio / 2, barrido, false, paint);
      anguloInicio += barrido + espacio;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.segmentos != segmentos || oldDelegate.trackColor != trackColor;
  }
}

class _BarraDato {
  final String etiqueta;
  final double valor;
  final String etiquetaMonto;
  final Color color;

  const _BarraDato({
    required this.etiqueta,
    required this.valor,
    required this.etiquetaMonto,
    required this.color,
  });
}

class _BarChartPanel extends StatelessWidget {
  final List<_BarraDato> barras;

  const _BarChartPanel({required this.barras});

  @override
  Widget build(BuildContext context) {
    final maxValor = barras.fold<double>(
      1.0,
      (acc, b) => b.valor > acc ? b.valor : acc,
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariantOf(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: SizedBox(
        height: 158,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: barras.map((b) {
            final proporcion = (b.valor / maxValor).clamp(0.0, 1.0);
            final altura = 14.0 + (82.0 * proporcion);

            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      b.etiquetaMonto,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: b.color,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 350),
                      height: altura,
                      width: 22,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            b.color,
                            b.color.withValues(alpha: 0.65),
                          ],
                        ),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(8),
                          bottom: Radius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      b.etiqueta,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondaryOf(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
