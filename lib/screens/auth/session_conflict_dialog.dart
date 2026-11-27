import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class SessionConflictDialog extends StatelessWidget {
  final String plataformaPrevia;
  final VoidCallback onConfirmarForzarCierre;

  const SessionConflictDialog({
    super.key,
    required this.plataformaPrevia,
    required this.onConfirmarForzarCierre,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 28),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              "Sesión Activa Detectada",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Actualmente tienes una sesión iniciada en la plataforma $plataformaPrevia.",
            style: TextStyle(fontSize: 14, color: AppColors.textPrimaryOf(context), height: 1.4),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariantOf(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderOf(context)),
            ),
            child: Text(
              "Por políticas de seguridad bancaria, solo puedes mantener una sesión abierta a la vez. Si continúas, la sesión anterior será finalizada inmediatamente.",
              style: TextStyle(fontSize: 12, color: AppColors.textSecondaryOf(context), height: 1.3),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text("Cancelar", style: TextStyle(color: AppColors.textSecondaryOf(context))),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            Navigator.of(context).pop();
            onConfirmarForzarCierre();
          },
          child: const Text("Cerrar otra sesión y continuar"),
        ),
      ],
    );
  }
}
