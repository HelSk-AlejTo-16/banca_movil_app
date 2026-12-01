import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/input_security_validator.dart';
import '../../core/widgets/glass_widgets.dart';
import '../../models/product_model.dart';
import '../../providers/catalog_provider.dart';
import '../payments/recharge_screen.dart';
import '../payments/service_payment_screen.dart';

class CatalogScreen extends StatefulWidget {
  final String? initialCategory;

  const CatalogScreen({super.key, this.initialCategory});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final catalog = context.read<CatalogProvider>();
      catalog.seleccionarCategoria(widget.initialCategory ?? "Todos");
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _volverArriba() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  void _navegarACompra(Producto producto) {
    if (producto.esRecarga) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => RechargeScreen(producto: producto)),
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ServicePaymentScreen(producto: producto)),
      );
    }
  }

  void _mostrarDetalleProducto(Producto p) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final legendLimpia =
            (p.legend ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
        return GlassSheet(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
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
                Row(
                  children: [
                    ServiceLogoAvatar(
                      idServicio: p.idServicio,
                      servicio: p.servicio,
                      fallbackIcon: p.icono,
                      colorCategoria: p.colorCategoria,
                      logoUrl: p.logoUrl,
                      size: 56,
                      borderRadius: 16,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.servicio,
                            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            p.producto,
                            style: TextStyle(fontSize: 14, color: AppColors.textSecondaryOf(ctx)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Chip(
                      label: Text(p.categoria),
                      backgroundColor: AppColors.surfaceVariantOf(ctx),
                      labelStyle: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimaryOf(ctx),
                      ),
                    ),
                    Chip(
                      avatar: const Icon(Icons.check_circle, size: 16, color: AppColors.success),
                      label: const Text("DISPONIBLE PARA COMPRA"),
                      backgroundColor: AppColors.success.withValues(alpha: 0.14),
                      labelStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariantOf(ctx),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderOf(ctx)),
                  ),
                  child: Column(
                    children: [
                      _DetalleFila(
                        etiqueta: "Precio / Tarifa",
                        valor: p.tienePrecioFijo
                            ? Formatters.formatearMoneda(p.precio)
                            : "Monto abierto según recibo",
                      ),
                      const Divider(height: 14),
                      _DetalleFila(
                        etiqueta: "Referencia requerida",
                        valor: p.esRecarga
                            ? "Número celular a 10 dígitos"
                            : (p.tipoReferencia.toLowerCase() == 'a'
                                ? "Alfanumérica / Contrato"
                                : "Numérica / Referencia de recibo"),
                      ),
                    ],
                  ),
                ),
                if (legendLimpia.isNotEmpty) ...[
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
                        const Icon(Icons.info_outline, size: 18, color: AppColors.info),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            legendLimpia,
                            style: TextStyle(fontSize: 12, height: 1.4, color: AppColors.textPrimaryOf(ctx)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _navegarACompra(p);
                  },
                  icon: Icon(p.esRecarga ? Icons.phone_android_rounded : Icons.payment_rounded),
                  label: const Text("Continuar a la Compra / Pago"),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    final isDark = AppColors.isDark(context);
    final accent = AppColors.accentOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);

    final mostrandoServicios = catalog.vistaPorServicios && catalog.servicioSeleccionado == null;
    final listaVacia = mostrandoServicios
        ? catalog.serviciosPagina.isEmpty
        : catalog.productos.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Pagos y Recargas"),
        actions: const [ThemeToggleButton()],
      ),
      body: Column(
        children: [
          // Buscador Glass
          GlassSurfaceBar(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: TextField(
              controller: _searchController,
              inputFormatters: InputSecurityValidator.textoSeguroFormatters(80),
              decoration: InputDecoration(
                hintText: "Buscar compañía o paquete (ej. CFE, Telcel)...",
                prefixIcon: Icon(Icons.search, color: textSecondary),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                          catalog.buscar("");
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onChanged: (val) {
                setState(() {});
                catalog.buscar(val);
              },
            ),
          ),

          // Chips de Categorías horizontales Glass
          GlassSurfaceBar(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: catalog.categoriasDisponibles.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final cat = catalog.categoriasDisponibles[index];
                  final isSelected =
                      catalog.categoriaSeleccionada.toLowerCase() == cat.toLowerCase();

                  return ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    selectedColor: accent,
                    backgroundColor: AppColors.surfaceVariantOf(context),
                    labelStyle: TextStyle(
                      color: isSelected
                          ? (isDark ? const Color(0xFF04111F) : Colors.white)
                          : textPrimary,
                      fontSize: 12.5,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (_) {
                      _volverArriba();
                      catalog.seleccionarCategoria(cat);
                    },
                  );
                },
              ),
            ),
          ),

          // Barra de modo (Servicios vs Productos), filtro activo y selector de tamaño de página
          GlassSurfaceBar(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _ModoSwitchBtn(
                  etiqueta: "Servicios",
                  icono: Icons.apps_rounded,
                  activo: mostrandoServicios,
                  onTap: () {
                    _volverArriba();
                    catalog.cambiarModoVista(true);
                  },
                ),
                const SizedBox(width: 8),
                _ModoSwitchBtn(
                  etiqueta: "Productos",
                  icono: Icons.view_list_rounded,
                  activo: !mostrandoServicios,
                  onTap: () {
                    _volverArriba();
                    catalog.cambiarModoVista(false);
                  },
                ),
                const Spacer(),
                if (catalog.totalElementos > 0)
                  Text(
                    "${catalog.rangoInicio}–${catalog.rangoFin} de ${catalog.totalElementos}",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
                const SizedBox(width: 8),
                PopupMenuButton<int>(
                  tooltip: "Elementos por página",
                  initialValue: catalog.tamanoPagina,
                  onSelected: (nuevo) {
                    _volverArriba();
                    catalog.cambiarTamanoPagina(nuevo);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 6, child: Text("6 por página")),
                    PopupMenuItem(value: 8, child: Text("8 por página")),
                    PopupMenuItem(value: 12, child: Text("12 por página")),
                    PopupMenuItem(value: 20, child: Text("20 por página")),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariantOf(context),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderOf(context)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "${catalog.tamanoPagina}/pág",
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: textPrimary,
                          ),
                        ),
                        Icon(Icons.arrow_drop_down_rounded, size: 18, color: textSecondary),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Chip de compañía seleccionada cuando se navega desde un Servicio hacia sus Productos
          if (catalog.servicioSeleccionado != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
              child: Align(
                alignment: Alignment.centerLeft,
                child: InputChip(
                  avatar: Icon(Icons.storefront_rounded, size: 16, color: accent),
                  label: Text(
                    "Compañía: ${catalog.servicioSeleccionado}",
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                  ),
                  deleteIcon: const Icon(Icons.close_rounded, size: 17),
                  onDeleted: () {
                    _volverArriba();
                    catalog.limpiarServicioSeleccionado();
                  },
                  backgroundColor: AppColors.surfaceVariantOf(context),
                ),
              ),
            ),

          // Lista Paginada (Servicios o Productos)
          Expanded(
            child: catalog.isLoading
                ? const Center(child: CircularProgressIndicator())
                : catalog.errorMessage != null
                    ? Center(
                        child: GlassCard(
                          margin: const EdgeInsets.all(24),
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.error_outline, size: 48, color: AppColors.danger),
                              const SizedBox(height: 12),
                              Text(
                                catalog.errorMessage!,
                                textAlign: TextAlign.center,
                                style: TextStyle(color: textPrimary),
                              ),
                              const SizedBox(height: 14),
                              ElevatedButton(
                                onPressed: () => catalog.cargarCatalogo(),
                                child: const Text("Reintentar"),
                              ),
                            ],
                          ),
                        ),
                      )
                    : listaVacia
                        ? Center(
                            child: Text(
                              mostrandoServicios
                                  ? "No se encontraron servicios para esta búsqueda."
                                  : "No se encontraron productos disponibles.",
                              style: TextStyle(color: textSecondary),
                            ),
                          )
                        : mostrandoServicios
                            ? ListView.separated(
                                controller: _scrollController,
                                padding: const EdgeInsets.all(16),
                                itemCount: catalog.serviciosPagina.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final serv = catalog.serviciosPagina[index];
                                  return _ServiceSummaryTile(
                                    resumen: serv,
                                    onTap: () {
                                      _volverArriba();
                                      catalog.seleccionarServicio(serv.servicio);
                                    },
                                  );
                                },
                              )
                            : ListView.separated(
                                controller: _scrollController,
                                padding: const EdgeInsets.all(16),
                                itemCount: catalog.productos.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final p = catalog.productos[index];
                                  return _ProductListTile(
                                    producto: p,
                                    onTap: () => _mostrarDetalleProducto(p),
                                  );
                                },
                              ),
          ),

          // Controles inferiores de Paginación Glassmorphism
          if (!catalog.isLoading && catalog.errorMessage == null && catalog.totalPaginas > 1)
            _BarraPaginacionGlass(
              paginaActual: catalog.paginaActual,
              totalPaginas: catalog.totalPaginas,
              onPaginaSeleccionada: (p) {
                _volverArriba();
                catalog.irAPagina(p);
              },
            ),
        ],
      ),
    );
  }
}

class _ModoSwitchBtn extends StatelessWidget {
  final String etiqueta;
  final IconData icono;
  final bool activo;
  final VoidCallback onTap;

  const _ModoSwitchBtn({
    required this.etiqueta,
    required this.icono,
    required this.activo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final accent = AppColors.accentOf(context);
    final colorTexto = activo
        ? (isDark ? const Color(0xFF04111F) : Colors.white)
        : AppColors.textPrimaryOf(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: activo ? accent : AppColors.surfaceVariantOf(context),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: activo ? accent : AppColors.borderOf(context),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icono,
              size: 15,
              color: colorTexto,
            ),
            const SizedBox(width: 5),
            Text(
              etiqueta,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: colorTexto,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceSummaryTile extends StatelessWidget {
  final ServicioResumen resumen;
  final VoidCallback onTap;

  const _ServiceSummaryTile({
    required this.resumen,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);
    final highlight = AppColors.highlightOf(context);

    String etiquetaRango;
    if (resumen.precioMaximo <= 0) {
      etiquetaRango = "Monto según recibo";
    } else if ((resumen.precioMaximo - resumen.precioMinimo).abs() < 0.01) {
      etiquetaRango = Formatters.formatearMoneda(resumen.precioMaximo);
    } else if (resumen.precioMinimo <= 0) {
      etiquetaRango = "Hasta ${Formatters.formatearMoneda(resumen.precioMaximo)}";
    } else {
      etiquetaRango =
          "${Formatters.formatearMoneda(resumen.precioMinimo)} – ${Formatters.formatearMoneda(resumen.precioMaximo)}";
    }

    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      onTap: onTap,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: ServiceLogoAvatar(
          idServicio: resumen.idServicio,
          servicio: resumen.servicio,
          fallbackIcon: resumen.icono,
          colorCategoria: resumen.colorCategoria,
          logoUrl: resumen.logoUrl,
          size: 46,
          borderRadius: 13,
        ),
        title: Text(
          resumen.servicio,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15.5,
            color: textPrimary,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariantOf(context),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  resumen.categoria,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
              ),
              Text(
                "${resumen.totalProductos} ${resumen.totalProductos == 1 ? 'producto' : 'productos'}",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: highlight,
                ),
              ),
              Text(
                "• $etiquetaRango",
                style: TextStyle(fontSize: 11.5, color: textSecondary),
              ),
            ],
          ),
        ),
        trailing: Icon(Icons.chevron_right_rounded, color: AppColors.textMutedOf(context)),
      ),
    );
  }
}

class _BarraPaginacionGlass extends StatelessWidget {
  final int paginaActual;
  final int totalPaginas;
  final ValueChanged<int> onPaginaSeleccionada;

  const _BarraPaginacionGlass({
    required this.paginaActual,
    required this.totalPaginas,
    required this.onPaginaSeleccionada,
  });

  List<int> _calcularPaginasVisibles() {
    const maxBotones = 5;
    if (totalPaginas <= maxBotones) {
      return List.generate(totalPaginas, (i) => i);
    }
    int inicio = paginaActual - 2;
    int fin = paginaActual + 2;
    if (inicio < 0) {
      fin += -inicio;
      inicio = 0;
    }
    if (fin >= totalPaginas) {
      inicio -= (fin - totalPaginas + 1);
      fin = totalPaginas - 1;
    }
    if (inicio < 0) inicio = 0;
    return [for (int i = inicio; i <= fin; i++) i];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final accent = AppColors.accentOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final paginas = _calcularPaginasVisibles();

    return SafeArea(
      top: false,
      child: GlassSurfaceBar(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: "Página anterior",
              visualDensity: VisualDensity.compact,
              onPressed: paginaActual > 0 ? () => onPaginaSeleccionada(paginaActual - 1) : null,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            const SizedBox(width: 4),
            ...paginas.map((idx) {
              final seleccionada = idx == paginaActual;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: InkWell(
                  onTap: seleccionada ? null : () => onPaginaSeleccionada(idx),
                  borderRadius: BorderRadius.circular(9),
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 32),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: seleccionada ? accent : AppColors.surfaceVariantOf(context),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: seleccionada ? accent : AppColors.borderOf(context),
                      ),
                    ),
                    child: Text(
                      "${idx + 1}",
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: seleccionada
                            ? (isDark ? const Color(0xFF04111F) : Colors.white)
                            : textPrimary,
                      ),
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(width: 4),
            IconButton(
              tooltip: "Página siguiente",
              visualDensity: VisualDensity.compact,
              onPressed: paginaActual < (totalPaginas - 1)
                  ? () => onPaginaSeleccionada(paginaActual + 1)
                  : null,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductListTile extends StatelessWidget {
  final Producto producto;
  final VoidCallback onTap;

  const _ProductListTile({
    required this.producto,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      onTap: onTap,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        leading: ServiceLogoAvatar(
          idServicio: producto.idServicio,
          servicio: producto.servicio,
          fallbackIcon: producto.icono,
          colorCategoria: producto.colorCategoria,
          logoUrl: producto.logoUrl,
          size: 44,
          borderRadius: 12,
        ),
        title: Text(
          producto.servicio,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: AppColors.textPrimaryOf(context),
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(
              producto.producto,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondaryOf(context)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariantOf(context),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    producto.categoria,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondaryOf(context),
                    ),
                  ),
                ),
                if (producto.tienePrecioFijo) ...[
                  const SizedBox(width: 8),
                  Text(
                    Formatters.formatearMoneda(producto.precio),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.highlightOf(context),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        trailing: Icon(Icons.chevron_right, color: AppColors.textMutedOf(context)),
      ),
    );
  }
}

class _DetalleFila extends StatelessWidget {
  final String etiqueta;
  final String valor;

  const _DetalleFila({required this.etiqueta, required this.valor});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(etiqueta, style: TextStyle(fontSize: 12, color: AppColors.textSecondaryOf(context))),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            valor,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimaryOf(context),
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}
