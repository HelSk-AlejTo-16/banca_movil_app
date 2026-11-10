import 'package:flutter/material.dart';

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
  });

  bool get esRecarga => tipoFront == 1;
  bool get esServicio => tipoFront != 1;
  bool get tienePrecioFijo => precio > 0;

  String get categoria {
    if (tipoFront == 1) return "Telefonía";
    String nombre = servicio.toUpperCase();
    if (nombre.contains("CFE") || nombre.contains("LUZ") || nombre.contains("ELECTR")) {
      return "Electricidad";
    }
    if (nombre.contains("AGUA") || nombre.contains("SIAPA") || nombre.contains("SACMEX") || nombre.contains("DAPA")) {
      return "Agua";
    }
    if (nombre.contains("TELMEX") || nombre.contains("TOTALPLAY") || nombre.contains("IZZI") || nombre.contains("MEGACABLE")) {
      return "Internet y TV";
    }
    if (nombre.contains("GAS") || nombre.contains("NATURGY")) {
      return "Gas";
    }
    if (nombre.contains("NETFLIX") || nombre.contains("SPOTIFY") || nombre.contains("AMAZON") || nombre.contains("UBER")) {
      return "Entretenimiento";
    }
    return "Servicios Públicos";
  }

  IconData get icono {
    if (tipoFront == 1) return Icons.phone_android_rounded;
    String nombre = servicio.toUpperCase();
    if (nombre.contains("CFE") || nombre.contains("LUZ")) return Icons.bolt_rounded;
    if (nombre.contains("AGUA")) return Icons.water_drop_rounded;
    if (nombre.contains("TELMEX") || nombre.contains("TOTALPLAY") || nombre.contains("IZZI")) return Icons.wifi_rounded;
    if (nombre.contains("GAS")) return Icons.local_fire_department_rounded;
    if (nombre.contains("NETFLIX") || nombre.contains("SPOTIFY") || nombre.contains("AMAZON")) return Icons.tv_rounded;
    return Icons.receipt_long_rounded;
  }

  Color get colorCategoria {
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
        return const Color(0xFF2B2D42);
    }
  }

  factory Producto.fromJson(Map<String, dynamic> json) {
    return Producto(
      idProducto: json['idProducto'] is int ? json['idProducto'] : int.tryParse(json['idProducto']?.toString() ?? '0') ?? 0,
      idServicio: json['idServicio'] is int ? json['idServicio'] : int.tryParse(json['idServicio']?.toString() ?? '0') ?? 0,
      servicio: json['servicio']?.toString() ?? '',
      producto: json['producto']?.toString() ?? '',
      precio: (json['precio'] is num) ? (json['precio'] as num).toDouble() : double.tryParse(json['precio']?.toString() ?? '0.0') ?? 0.0,
      tipoFront: json['tipoFront'] is int ? json['tipoFront'] : int.tryParse(json['tipoFront']?.toString() ?? '2') ?? 2,
      tipoReferencia: json['tipoReferencia']?.toString() ?? 'c',
      hasDigitoVerificador: json['hasDigitoVerificador'] == true,
      legend: json['legend']?.toString(),
      activo: json['activo'] != false,
    );
  }
}
