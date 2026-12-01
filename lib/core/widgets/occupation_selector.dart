import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/ocupaciones_catalog.dart';
import '../utils/input_security_validator.dart';
import 'glass_widgets.dart';

/// Campo de selección cerrada de ocupación con buscador integrado.
/// Escribe el valor elegido en [controller] para mantener compatibilidad con los formularios existentes.
class OccupationSelectorField extends FormField<String> {
  OccupationSelectorField({
    super.key,
    required TextEditingController controller,
    String labelText = "Ocupación *",
    String? errorText,
    VoidCallback? onChanged,
  }) : super(
          initialValue: controller.text,
          validator: (v) => (v == null || v.trim().isEmpty)
              ? "Selecciona tu ocupación"
              : null,
          builder: (state) {
            final context = state.context;
            final valor = state.value ?? '';

            Future<void> abrir() async {
              final elegido = await showModalBottomSheet<String>(
                context: context,
                isScrollControlled: true,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                builder: (_) => _OccupationPickerSheet(seleccionActual: valor),
              );
              if (elegido != null) {
                controller.text = elegido;
                state.didChange(elegido);
                onChanged?.call();
              }
            }

            return InkWell(
              onTap: abrir,
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: labelText,
                  prefixIcon: const Icon(Icons.work_outline_rounded),
                  suffixIcon: const Icon(Icons.arrow_drop_down_rounded),
                  errorText: errorText ?? state.errorText,
                  errorMaxLines: 2,
                ),
                isEmpty: valor.isEmpty,
                child: Text(
                  valor.isEmpty ? "Toca para seleccionar" : valor,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: valor.isEmpty
                        ? AppColors.textMutedOf(context)
                        : AppColors.textPrimaryOf(context),
                  ),
                ),
              ),
            );
          },
        );
}

class _OccupationPickerSheet extends StatefulWidget {
  final String seleccionActual;

  const _OccupationPickerSheet({required this.seleccionActual});

  @override
  State<_OccupationPickerSheet> createState() => _OccupationPickerSheetState();
}

class _OccupationPickerSheetState extends State<_OccupationPickerSheet> {
  String _query = '';
  List<String> _catalogo = OcupacionesCatalog.todas;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarDesdeApi();
  }

  Future<void> _cargarDesdeApi() async {
    final datos = await OcupacionesCatalog.consultarOcupacionesApi();
    if (!mounted) return;
    setState(() {
      _catalogo = datos;
      _cargando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.toLowerCase();
    final lista = _catalogo
        .where((o) => q.isEmpty || o.toLowerCase().contains(q))
        .toList();
    final altura = MediaQuery.of(context).size.height * 0.75;
    final accent = AppColors.accentOf(context);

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
              const Text(
                "Selecciona tu ocupación",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                autofocus: false,
                inputFormatters: InputSecurityValidator.textoSeguroFormatters(60),
                decoration: const InputDecoration(
                  hintText: "Buscar (ej. contador, docente, médico)...",
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => _query = v.trim()),
              ),
              const SizedBox(height: 8),
              if (_cargando)
                const LinearProgressIndicator(minHeight: 2),
              Expanded(
                child: lista.isEmpty
                    ? Center(
                        child: TextButton(
                          onPressed: () => Navigator.of(context).pop(OcupacionesCatalog.otra),
                          child: const Text("Sin resultados. Elegir \"Otra ocupación\""),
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
                                fontWeight: seleccionado ? FontWeight.bold : FontWeight.normal,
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
