import 'package:flutter/material.dart';
import '../core/constants/api_constants.dart';

class PaginaCatalogo<T> {
  final List<T> contenido;
  final int pagina;
  final int tamano;
  final int totalElementos;
  final int totalPaginas;
  final bool primera;
  final bool ultima;

  const PaginaCatalogo({
    required this.contenido,
    required this.pagina,
    required this.tamano,
    required this.totalElementos,
    required this.totalPaginas,
    required this.primera,
    required this.ultima,
  });
}

class CatalogVisualHelper {
  CatalogVisualHelper._();

  static String clasificarCategoria(int tipoFront, String servicio) {
    if (tipoFront == 1) return "Telefonía";
    final nombre = servicio.toUpperCase();
    if (nombre.contains("CFE") || nombre.contains("LUZ") || nombre.contains("ELECTR")) {
      return "Electricidad";
    }
    if (nombre.contains("AGUA") ||
        nombre.contains("SIAPA") ||
        nombre.contains("SACMEX") ||
        nombre.contains("DAPA")) {
      return "Agua";
    }
    if (nombre.contains("TELMEX") ||
        nombre.contains("TOTALPLAY") ||
        nombre.contains("IZZI") ||
        nombre.contains("MEGACABLE")) {
      return "Internet y TV";
    }
    if (nombre.contains("GAS") || nombre.contains("NATURGY")) {
      return "Gas";
    }
    if (nombre.contains("NETFLIX") ||
        nombre.contains("SPOTIFY") ||
        nombre.contains("AMAZON") ||
        nombre.contains("UBER")) {
      return "Entretenimiento";
    }
    return "Servicios Públicos";
  }

  static IconData iconoDe(int tipoFront, String servicio) {
    if (tipoFront == 1) return Icons.phone_android_rounded;
    final nombre = servicio.toUpperCase();
    if (nombre.contains("CFE") || nombre.contains("LUZ")) return Icons.bolt_rounded;
    if (nombre.contains("AGUA") ||
        nombre.contains("SIAPA") ||
        nombre.contains("SACMEX") ||
        nombre.contains("DAPA")) {
      return Icons.water_drop_rounded;
    }
    if (nombre.contains("TELMEX") ||
        nombre.contains("TOTALPLAY") ||
        nombre.contains("IZZI") ||
        nombre.contains("MEGACABLE")) {
      return Icons.wifi_rounded;
    }
    if (nombre.contains("GAS") || nombre.contains("NATURGY")) {
      return Icons.local_fire_department_rounded;
    }
    if (nombre.contains("NETFLIX") ||
        nombre.contains("SPOTIFY") ||
        nombre.contains("AMAZON") ||
        nombre.contains("UBER")) {
      return Icons.tv_rounded;
    }
    return Icons.receipt_long_rounded;
  }

  static Color colorDeCategoria(String categoria) {
    switch (categoria) {
      case "Telefonía":
        return const Color(0xFF0066FF);
      case "Electricidad":
        return const Color(0xFFFFA000);
      case "Agua":
        return const Color(0xFF00B4D8);
      case "Internet y TV":
        return const Color(0xFF7209B7);
      case "Gas":
        return const Color(0xFFE63946);
      case "Entretenimiento":
        return const Color(0xFFE50914);
      default:
        return const Color(0xFF008F7A);
    }
  }

  /// Resuelve el logotipo del servicio/producto (`getServiceLogo`).
  /// Apunta siempre al endpoint `/productos/getServiceLogo` del backend, donde
  /// las imágenes se almacenan en PostgreSQL para evitar peticiones repetidas.
  static String getServiceLogo(
    int idServicio,
    String servicio, {
    String? logoUrl,
  }) {
    if (logoUrl != null && logoUrl.trim().isNotEmpty) {
      final raw = logoUrl.trim();
      if (raw.startsWith('http://') || raw.startsWith('https://')) {
        return raw;
      }
      final prefix = raw.startsWith('/') ? '' : '/';
      return '${ApiConstants.baseUrl}$prefix$raw';
    }

    final srv = Uri.encodeComponent(servicio.trim());
    return '${ApiConstants.baseUrl}${ApiConstants.getServiceLogo}?idServicio=$idServicio&servicio=$srv';
  }
}

class ServiceLogoAvatar extends StatelessWidget {
  final int idServicio;
  final String servicio;
  final IconData fallbackIcon;
  final Color colorCategoria;
  final String? logoUrl;
  final double size;
  final double borderRadius;

  const ServiceLogoAvatar({
    super.key,
    required this.idServicio,
    required this.servicio,
    required this.fallbackIcon,
    required this.colorCategoria,
    this.logoUrl,
    this.size = 46,
    this.borderRadius = 13,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = CatalogVisualHelper.getServiceLogo(
      idServicio,
      servicio,
      logoUrl: logoUrl,
    );

    Widget buildFallback() {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: colorCategoria.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: Icon(
          fallbackIcon,
          color: colorCategoria,
          size: size * 0.48,
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colorCategoria.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.network(
        resolvedUrl,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => buildFallback(),
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) {
            return Padding(
              padding: EdgeInsets.all(size * 0.14),
              child: child,
            );
          }
          return buildFallback();
        },
      ),
    );
  }
}

class ServicioResumen {
  final int idServicio;
  final String servicio;
  final int tipoFront;
  final String categoria;
  final int totalProductos;
  final double precioMinimo;
  final double precioMaximo;
  final String? logoUrl;

  const ServicioResumen({
    required this.idServicio,
    required this.servicio,
    required this.tipoFront,
    required this.categoria,
    required this.totalProductos,
    required this.precioMinimo,
    required this.precioMaximo,
    this.logoUrl,
  });

  bool get esRecarga => tipoFront == 1;
  IconData get icono => CatalogVisualHelper.iconoDe(tipoFront, servicio);
  Color get colorCategoria => CatalogVisualHelper.colorDeCategoria(categoria);
  String get serviceLogoUrl =>
      CatalogVisualHelper.getServiceLogo(idServicio, servicio, logoUrl: logoUrl);

  factory ServicioResumen.fromJson(Map<String, dynamic> json) {
    final servicioStr = json['servicio']?.toString() ?? '';
    final tipo = json['tipoFront'] is int
        ? json['tipoFront'] as int
        : int.tryParse(json['tipoFront']?.toString() ?? '2') ?? 2;
    return ServicioResumen(
      idServicio: json['idServicio'] is int
          ? json['idServicio'] as int
          : int.tryParse(json['idServicio']?.toString() ?? '0') ?? 0,
      servicio: servicioStr,
      tipoFront: tipo,
      categoria: json['categoria']?.toString() ??
          CatalogVisualHelper.clasificarCategoria(tipo, servicioStr),
      totalProductos: json['totalProductos'] is int
          ? json['totalProductos'] as int
          : int.tryParse(json['totalProductos']?.toString() ?? '1') ?? 1,
      precioMinimo: (json['precioMinimo'] is num)
          ? (json['precioMinimo'] as num).toDouble()
          : double.tryParse(json['precioMinimo']?.toString() ?? '0.0') ?? 0.0,
      precioMaximo: (json['precioMaximo'] is num)
          ? (json['precioMaximo'] as num).toDouble()
          : double.tryParse(json['precioMaximo']?.toString() ?? '0.0') ?? 0.0,
      logoUrl: json['logoUrl']?.toString(),
    );
  }
}

class Producto {
  final int idProducto;
  final int idServicio;
  final String servicio;
  final String producto;
  final double precio;
  final int tipoFront;
  final String tipoReferencia;
  final bool hasDigitoVerificador;
  final String? legend;
  final bool activo;
  final String? logoUrl;

  Producto({
    required this.idProducto,
    required this.idServicio,
    required this.servicio,
    required this.producto,
    required this.precio,
    required this.tipoFront,
    required this.tipoReferencia,
    required this.hasDigitoVerificador,
    this.legend,
    this.activo = true,
    this.logoUrl,
  });

  bool get esRecarga => tipoFront == 1;
  bool get esServicio => tipoFront != 1;
  bool get tienePrecioFijo => precio > 0;

  String get categoria => CatalogVisualHelper.clasificarCategoria(tipoFront, servicio);
  IconData get icono => CatalogVisualHelper.iconoDe(tipoFront, servicio);
  Color get colorCategoria => CatalogVisualHelper.colorDeCategoria(categoria);
  String get serviceLogoUrl =>
      CatalogVisualHelper.getServiceLogo(idServicio, servicio, logoUrl: logoUrl);

  factory Producto.fromJson(Map<String, dynamic> json) {
    return Producto(
      idProducto: json['idProducto'] is int
          ? json['idProducto'] as int
          : int.tryParse(json['idProducto']?.toString() ?? '0') ?? 0,
      idServicio: json['idServicio'] is int
          ? json['idServicio'] as int
          : int.tryParse(json['idServicio']?.toString() ?? '0') ?? 0,
      servicio: json['servicio']?.toString() ?? '',
      producto: json['producto']?.toString() ?? '',
      precio: (json['precio'] is num)
          ? (json['precio'] as num).toDouble()
          : double.tryParse(json['precio']?.toString() ?? '0.0') ?? 0.0,
      tipoFront: json['tipoFront'] is int
          ? json['tipoFront'] as int
          : int.tryParse(json['tipoFront']?.toString() ?? '2') ?? 2,
      tipoReferencia: json['tipoReferencia']?.toString() ?? 'c',
      hasDigitoVerificador: json['hasDigitoVerificador'] == true,
      legend: () {
        final raw = json['legend']?.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
        return (raw == null || raw.isEmpty) ? null : raw;
      }(),
      activo: json['activo'] != false,
      logoUrl: json['logoUrl']?.toString(),
    );
  }
}
