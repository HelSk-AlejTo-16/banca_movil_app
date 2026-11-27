import 'package:flutter/material.dart';

class AppColors {
  // Primarios Institucionales
  static const Color primary = Color(0xFF0A2540);       // Navy bancario profundo
  static const Color primaryLight = Color(0xFF1E3A5F);  // Navy medio
  static const Color accent = Color(0xFF0057E7);        // Azul fintech alto contraste
  static const Color accentSecondary = Color(0xFF00B894); // Turquesa / Verde esmeralda

  // Fondos y Superficies (Claro)
  static const Color background = Color(0xFFDCE8FA);
  static const Color surface = Colors.white;
  static const Color surfaceVariant = Color(0xFFE2ECF8);

  // Fondos y Superficies (Oscuro)
  static const Color darkBackground = Color(0xFF060D1A);
  static const Color darkSurface = Color(0xFF0F1E36);
  static const Color darkSurfaceVariant = Color(0xFF162947);
  static const Color darkAccent = Color(0xFF38BDF8);

  // Textos y Contraste (Claro - Alto contraste sobre cristal)
  static const Color textPrimary = Color(0xFF0A192F);
  static const Color textSecondary = Color(0xFF334155);
  static const Color textMuted = Color(0xFF475569);

  // Textos y Contraste (Oscuro)
  static const Color darkTextPrimary = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  static const Color darkTextMuted = Color(0xFF64748B);

  // Estados
  static const Color success = Color(0xFF00D09C);
  static const Color successLight = Color(0xFF047857);
  static const Color warning = Color(0xFFD97706);
  static const Color danger = Color(0xFFDC2626);
  static const Color info = Color(0xFF0284C7);

  // Bordes y Divisores
  static const Color border = Color(0xFF94A3B8);
  static const Color darkBorder = Color(0x33FFFFFF);

  // Helpers adaptativos según brillo del tema activo
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color textPrimaryOf(BuildContext context) =>
      isDark(context) ? darkTextPrimary : textPrimary;

  static Color textSecondaryOf(BuildContext context) =>
      isDark(context) ? darkTextSecondary : textSecondary;

  static Color textMutedOf(BuildContext context) =>
      isDark(context) ? darkTextMuted : textMuted;

  static Color surfaceVariantOf(BuildContext context) => isDark(context)
      ? Colors.white.withValues(alpha: 0.09)
      : const Color(0xFFE2ECF8).withValues(alpha: 0.80);

  static Color borderOf(BuildContext context) => isDark(context)
      ? Colors.white.withValues(alpha: 0.22)
      : const Color(0xFF94A3B8).withValues(alpha: 0.55);

  static Color accentOf(BuildContext context) =>
      isDark(context) ? darkAccent : accent;

  static Color highlightOf(BuildContext context) =>
      isDark(context) ? darkAccent : primary;

  static Color incomeColorOf(BuildContext context) =>
      isDark(context) ? success : successLight;

  static Color expenseColorOf(BuildContext context) =>
      isDark(context) ? const Color(0xFFFB7185) : const Color(0xFFBE123C);
}
