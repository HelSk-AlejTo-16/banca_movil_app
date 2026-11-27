import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../constants/app_colors.dart';

/// Fondo ambiental con gradiente y orbes cromáticos para hacer visible
/// el efecto glassmorphism tanto en Modo Claro como en Modo Oscuro.
class GlassBackground extends StatelessWidget {
  final Widget child;

  const GlassBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: RepaintBoundary(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? const [
                          Color(0xFF040914),
                          Color(0xFF0A192F),
                          Color(0xFF061527),
                        ]
                      : const [
                          Color(0xFFBDD5FB),
                          Color(0xFFDCEBFF),
                          Color(0xFFBEEAE4),
                        ],
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: -90,
                    left: -70,
                    child: _GlowOrb(
                      size: 310,
                      color: isDark
                          ? AppColors.darkAccent.withValues(alpha: 0.32)
                          : const Color(0xFF2563EB).withValues(alpha: 0.34),
                    ),
                  ),
                  Positioned(
                    top: 150,
                    right: -100,
                    child: _GlowOrb(
                      size: 340,
                      color: isDark
                          ? AppColors.accentSecondary.withValues(alpha: 0.26)
                          : const Color(0xFF0D9488).withValues(alpha: 0.30),
                    ),
                  ),
                  Positioned(
                    bottom: 80,
                    left: -80,
                    child: _GlowOrb(
                      size: 290,
                      color: isDark
                          ? const Color(0xFF6366F1).withValues(alpha: 0.26)
                          : const Color(0xFF4F46E5).withValues(alpha: 0.24),
                    ),
                  ),
                  Positioned(
                    bottom: -110,
                    right: 20,
                    child: _GlowOrb(
                      size: 320,
                      color: isDark
                          ? const Color(0xFF0066FF).withValues(alpha: 0.28)
                          : const Color(0xFF0284C7).withValues(alpha: 0.28),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _GlowOrb extends StatelessWidget {
  final double size;
  final Color color;

  const _GlowOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color,
            color.withValues(alpha: 0.0),
          ],
        ),
      ),
    );
  }
}

/// Panel de cristal esmerilado con desenfoque Gaussiano, alta legibilidad en Modo Claro
/// y reflejo luminoso en Modo Oscuro.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final Color? borderColor;
  final double blurSigma;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.borderRadius = 18,
    this.onTap,
    this.gradient,
    this.borderColor,
    this.blurSigma = 20,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final effectiveRadius = BorderRadius.circular(borderRadius);
    final effectiveGradient = gradient ??
        LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  Colors.white.withValues(alpha: 0.13),
                  Colors.white.withValues(alpha: 0.04),
                ]
              : [
                  Colors.white.withValues(alpha: 0.78),
                  Colors.white.withValues(alpha: 0.58),
                ],
        );
    final effectiveBorder = borderColor ??
        (isDark
            ? Colors.white.withValues(alpha: 0.22)
            : const Color(0xFF60A5FA).withValues(alpha: 0.45));

    Widget content = BackdropFilter(
      filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: effectiveGradient,
          borderRadius: effectiveRadius,
          border: Border.all(color: effectiveBorder, width: isDark ? 1.3 : 1.4),
        ),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );

    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: effectiveRadius,
          child: content,
        ),
      );
    }

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: effectiveRadius,
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.35)
                : const Color(0xFF0A2540).withValues(alpha: 0.12),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: effectiveRadius,
        child: content,
      ),
    );
  }
}

/// Barra/panel translúcido esmerilado para buscadores, pestañas y filtros.
class GlassSurfaceBar extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const GlassSurfaceBar({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.07)
                : Colors.white.withValues(alpha: 0.72),
            border: Border(
              bottom: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.16)
                    : const Color(0xFF94A3B8).withValues(alpha: 0.45),
                width: 1.2,
              ),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Contenedor glassmorphism para hojas inferiores (`showModalBottomSheet`).
class GlassSheet extends StatelessWidget {
  final Widget child;
  final double borderRadius;

  const GlassSheet({
    super.key,
    required this.child,
    this.borderRadius = 24,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final radius = BorderRadius.vertical(top: Radius.circular(borderRadius));

    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [
                      const Color(0xD910223A),
                      const Color(0xCC091526),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.90),
                      const Color(0xFFE8F1FF).withValues(alpha: 0.88),
                    ],
            ),
            border: Border(
              top: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.24)
                    : const Color(0xFF60A5FA).withValues(alpha: 0.55),
                width: 1.4,
              ),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Botón reutilizable para alternar entre Modo Oscuro y Modo Claro.
class ThemeToggleButton extends StatelessWidget {
  final Color? iconColor;

  const ThemeToggleButton({super.key, this.iconColor});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkMode;

    return IconButton(
      tooltip: isDark ? "Cambiar a modo claro" : "Cambiar a modo oscuro",
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: Icon(
          isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
          key: ValueKey(isDark),
          color: iconColor,
        ),
      ),
      onPressed: () => themeProvider.toggleTheme(),
    );
  }
}
