import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/input_security_validator.dart';
import '../../core/widgets/glass_widgets.dart';
import '../../models/admin_models.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import 'admin_user_detail_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.esAdmin) {
        context.read<AdminProvider>().cargarDashboard(resetPagina: true);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      context.read<AdminProvider>().actualizarFiltros(busqueda: value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final admin = context.watch<AdminProvider>();

    if (!auth.esAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text("Panel de Administración")),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: GlassCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 48,
                    color: AppColors.danger,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "Acceso Restringido",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Esta sección es exclusiva para cuentas con rol administrador (ROLE_ADMIN).",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondaryOf(context)),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text("Volver"),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final resumen = admin.resumen;
    final pagina = admin.paginaUsuarios;
    final usuarios = admin.usuarios;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Administración de Usuarios"),
        actions: [
          IconButton(
            tooltip: "Actualizar",
            icon: const Icon(Icons.refresh_rounded),
            onPressed: admin.isLoading
                ? null
                : () => admin.cargarDashboard(),
          ),
          const ThemeToggleButton(),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => admin.cargarDashboard(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (admin.errorMessage != null) ...[
                    GlassCard(
                      borderColor: AppColors.danger.withValues(alpha: 0.5),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.danger,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              admin.errorMessage!,
                              style: const TextStyle(color: AppColors.danger),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Métricas generales del sistema
                  if (resumen != null) ...[
                    Text(
                      "Resumen del Sistema",
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                    const SizedBox(height: 10),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final cols = constraints.maxWidth >= 720 ? 4 : 2;
                        return GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: cols,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: cols == 4 ? 1.55 : 1.75,
                          children: [
                            _KpiCard(
                              label: "Clientes",
                              value: "${resumen.totalClientes}",
                              detail:
                                  "${resumen.clientesActivos} activos • ${resumen.clientesInactivos} inactivos",
                              icon: Icons.people_alt_rounded,
                              color: AppColors.accentOf(context),
                            ),
                            _KpiCard(
                              label: "Bloqueados",
                              value: "${resumen.usuariosBloqueados}",
                              detail: "${resumen.totalCuentas} cuentas bancarias",
                              icon: Icons.lock_person_rounded,
                              color: resumen.usuariosBloqueados > 0
                                  ? AppColors.warning
                                  : AppColors.success,
                            ),
                            _KpiCard(
                              label: "Saldo Sistema",
                              value: Formatters.formatearMoneda(
                                resumen.saldoTotalSistema,
                              ),
                              detail: "Suma total en cuentas",
                              icon: Icons.account_balance_wallet_rounded,
                              color: AppColors.incomeColorOf(context),
                            ),
                            _KpiCard(
                              label: "Operaciones",
                              value: "${resumen.totalPagos}",
                              detail: "${resumen.pagosFallidos} con incidencia",
                              icon: Icons.receipt_long_rounded,
                              color: resumen.pagosFallidos > 0
                                  ? AppColors.danger
                                  : AppColors.info,
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Barra de búsqueda y filtros
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _searchController,
                          inputFormatters:
                              InputSecurityValidator.textoSeguroFormatters(100),
                          onChanged: _onSearchChanged,
                          onSubmitted: (val) =>
                              admin.actualizarFiltros(busqueda: val),
                          decoration: InputDecoration(
                            hintText:
                                "Buscar por nombre, correo, CURP, RFC o teléfono...",
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.close_rounded),
                                    onPressed: () {
                                      _searchController.clear();
                                      admin.actualizarFiltros(busqueda: '');
                                    },
                                  )
                                : null,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilterChip(
                              label: const Text("Todos"),
                              selected: admin.filtroActivo == null &&
                                  !admin.soloBloqueados &&
                                  admin.filtroRol == null,
                              onSelected: (_) => admin.actualizarFiltros(
                                limpiarActivo: true,
                                limpiarRol: true,
                                soloBloqueados: false,
                              ),
                            ),
                            FilterChip(
                              label: const Text("Activos"),
                              selected: admin.filtroActivo == true,
                              onSelected: (sel) => admin.actualizarFiltros(
                                activo: sel ? true : null,
                                limpiarActivo: !sel,
                              ),
                            ),
                            FilterChip(
                              label: const Text("Inactivos"),
                              selected: admin.filtroActivo == false,
                              onSelected: (sel) => admin.actualizarFiltros(
                                activo: sel ? false : null,
                                limpiarActivo: !sel,
                              ),
                            ),
                            FilterChip(
                              label: const Text("Bloqueados"),
                              selected: admin.soloBloqueados,
                              onSelected: (sel) => admin.actualizarFiltros(
                                soloBloqueados: sel,
                              ),
                            ),
                            FilterChip(
                              label: const Text("Administradores"),
                              selected: admin.filtroRol == 'ROLE_ADMIN',
                              onSelected: (sel) => admin.actualizarFiltros(
                                rol: sel ? 'ROLE_ADMIN' : null,
                                limpiarRol: !sel,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Usuarios (${pagina?.totalElementos ?? usuarios.length})",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                      if (admin.isLoading)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (!admin.isLoading && usuarios.isEmpty)
                    GlassCard(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Column(
                          children: [
                            Icon(
                              Icons.person_search_rounded,
                              size: 42,
                              color: AppColors.textSecondaryOf(context),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              "No se encontraron usuarios con los filtros actuales.",
                              style: TextStyle(
                                color: AppColors.textSecondaryOf(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: usuarios.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final user = usuarios[index];
                        return _AdminUserCard(
                          usuario: user,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => AdminUserDetailScreen(
                                  usuarioInicial: user,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),

                  if (pagina != null && pagina.totalPaginas > 1) ...[
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: pagina.primera || admin.isLoading
                              ? null
                              : () => admin.cambiarPagina(pagina.pagina - 1),
                          icon: const Icon(Icons.chevron_left_rounded),
                          label: const Text("Anterior"),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Text(
                            "Página ${pagina.pagina + 1} de ${pagina.totalPaginas}",
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: pagina.ultima || admin.isLoading
                              ? null
                              : () => admin.cambiarPagina(pagina.pagina + 1),
                          icon: const Icon(Icons.chevron_right_rounded),
                          label: const Text("Siguiente"),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final String detail;
  final IconData icon;
  final Color color;

  const _KpiCard({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondaryOf(context),
                  ),
                ),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimaryOf(context),
              ),
            ),
          ),
          Text(
            detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textMutedOf(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminUserCard extends StatelessWidget {
  final AdminUsuarioItem usuario;
  final VoidCallback onTap;

  const _AdminUserCard({
    required this.usuario,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final inicial = usuario.nombreCompleto.trim().isNotEmpty
        ? usuario.nombreCompleto.trim()[0].toUpperCase()
        : 'U';

    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: (usuario.esAdmin
                    ? AppColors.warning
                    : AppColors.accentOf(context))
                .withValues(alpha: 0.16),
            child: Text(
              inicial,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: usuario.esAdmin
                    ? AppColors.warning
                    : AppColors.accentOf(context),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  usuario.nombreCompleto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  usuario.correo.isNotEmpty ? usuario.correo : usuario.curp,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondaryOf(context),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _MiniBadge(
                      text: usuario.esAdmin ? "ADMIN" : "USUARIO",
                      color: usuario.esAdmin
                          ? AppColors.warning
                          : AppColors.accentOf(context),
                    ),
                    _MiniBadge(
                      text: usuario.activo ? "ACTIVO" : "INACTIVO",
                      color: usuario.activo
                          ? AppColors.incomeColorOf(context)
                          : AppColors.danger,
                    ),
                    if (usuario.bloqueado)
                      const _MiniBadge(
                        text: "BLOQUEADO",
                        color: AppColors.danger,
                      ),
                    if (usuario.plataformaActiva != null &&
                        usuario.plataformaActiva!.isNotEmpty)
                      _MiniBadge(
                        text: "EN LÍNEA (${usuario.plataformaActiva})",
                        color: AppColors.info,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Formatters.formatearMoneda(usuario.saldoTotal),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
              Text(
                "${usuario.cuentas.length} cta(s)",
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textMutedOf(context),
                ),
              ),
              const SizedBox(height: 4),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondaryOf(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  final String text;
  final Color color;

  const _MiniBadge({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}
