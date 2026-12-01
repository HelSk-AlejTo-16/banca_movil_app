import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../utils/input_security_validator.dart';
import 'glass_widgets.dart';

/// Selector con buscador en modal para catálogos dinámicos (país, estado, ciudad, colonia).
/// Permite escribir un valor personalizado de respaldo únicamente cuando [allowCustom] es true.
class SearchableCatalogField extends FormField<String> {
  SearchableCatalogField({
    super.key,
    required String? value,
    required List<String> items,
    required String labelText,
    required IconData prefixIcon,
    required ValueChanged<String> onSelected,
    String? helperText,
    String? errorText,
    String searchHint = "Buscar...",
    String sheetTitle = "Selecciona una opción",
    String emptyMessage = "Sin resultados disponibles",
    bool isLoading = false,
    bool enabled = true,
    bool allowCustom = false,
    int maxCustomLength = 100,
    super.validator,
  }) : super(
          initialValue: value,
          builder: (state) {
            final context = state.context;
            final actual = (value ?? state.value ?? '').trim();

            Future<void> abrir() async {
              if (!enabled || isLoading) return;
              final elegido = await showModalBottomSheet<String>(
                context: context,
                isScrollControlled: true,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                builder: (_) => _SearchableCatalogSheet(
                  items: items,
                  seleccionActual: actual,
                  sheetTitle: sheetTitle,
                  searchHint: searchHint,
                  emptyMessage: emptyMessage,
                  allowCustom: allowCustom,
                  maxCustomLength: maxCustomLength,
                ),
              );
              if (elegido != null && elegido.trim().isNotEmpty) {
                final limpio = InputSecurityValidator.limpiar(elegido);
                state.didChange(limpio);
                onSelected(limpio);
              }
            }

            return InkWell(
              onTap: (enabled && !isLoading) ? abrir : null,
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: labelText,
                  prefixIcon: Icon(prefixIcon),
                  helperText: helperText,
                  helperMaxLines: 2,
                  errorText: errorText ?? state.errorText,
                  errorMaxLines: 2,
                  suffixIcon: isLoading
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : const Icon(Icons.arrow_drop_down_rounded),
                ),
                isEmpty: actual.isEmpty,
                child: Text(
                  actual.isEmpty
                      ? (isLoading ? "Cargando desde la API..." : "Toca para seleccionar")
                      : actual,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: actual.isEmpty
                        ? AppColors.textMutedOf(context)
                        : AppColors.textPrimaryOf(context),
                  ),
                ),
              ),
            );
          },
        );
}

class _SearchableCatalogSheet extends StatefulWidget {
  final List<String> items;
  final String seleccionActual;
  final String sheetTitle;
  final String searchHint;
  final String emptyMessage;
  final bool allowCustom;
  final int maxCustomLength;

  const _SearchableCatalogSheet({
    required this.items,
    required this.seleccionActual,
    required this.sheetTitle,
    required this.searchHint,
    required this.emptyMessage,
    required this.allowCustom,
    required this.maxCustomLength,
  });

  @override
  State<_SearchableCatalogSheet> createState() => _SearchableCatalogSheetState();
}

class _SearchableCatalogSheetState extends State<_SearchableCatalogSheet> {
  String _query = '';

  static String _sinAcentos(String input) {
    return input
        .trim()
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n');
  }

  @override
  Widget build(BuildContext context) {
    final q = _sinAcentos(_query);
    final lista = widget.items
        .where((item) => q.isEmpty || _sinAcentos(item).contains(q))
        .toList();
    final altura = MediaQuery.of(context).size.height * 0.75;
    final accent = AppColors.accentOf(context);
    final textoLimpio = InputSecurityValidator.limpiar(_query);
    final errorCustom = textoLimpio.isEmpty
        ? null
        : InputSecurityValidator.validarTextoSeguro(
            textoLimpio,
            "El valor",
            min: 2,
            max: widget.maxCustomLength,
          );
    final coincideExacto = lista.any((e) => _sinAcentos(e) == q);
    final mostrarOpcionPersonalizada =
        widget.allowCustom && q.isNotEmpty && !coincideExacto && errorCustom == null;

    return GlassSheet(
      child: SizedBox(
        height: altura,
        child: Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 8,
          ),
          child: Column(
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderOf(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                widget.sheetTitle,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                autofocus: false,
                inputFormatters:
                    InputSecurityValidator.textoSeguroFormatters(widget.maxCustomLength),
                decoration: InputDecoration(
                  hintText: widget.searchHint,
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
              if (mostrarOpcionPersonalizada) ...[
                const SizedBox(height: 8),
                ListTile(
                  dense: true,
                  leading: Icon(Icons.add_circle_outline, color: accent),
                  title: Text('Usar "$textoLimpio"'),
                  onTap: () => Navigator.of(context).pop(textoLimpio),
                ),
                Divider(height: 1, color: AppColors.borderOf(context)),
              ] else
                const SizedBox(height: 8),
              Expanded(
                child: lista.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            widget.allowCustom
                                ? "${widget.emptyMessage}. Escribe arriba el nombre para usarlo."
                                : widget.emptyMessage,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textSecondaryOf(context)),
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: lista.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          color: AppColors.borderOf(context),
                        ),
                        itemBuilder: (_, i) {
                          final item = lista[i];
                          final seleccionado = item == widget.seleccionActual;
                          return ListTile(
                            dense: true,
                            title: Text(
                              item,
                              style: TextStyle(
                                fontWeight:
                                    seleccionado ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                            trailing: seleccionado
                                ? Icon(Icons.check_circle, color: accent, size: 20)
                                : null,
                            onTap: () => Navigator.of(context).pop(item),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
