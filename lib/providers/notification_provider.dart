import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../services/storage_service.dart';

class AppNotificationItem {
  final String id;
  final String titulo;
  final String mensaje;
  final String tipo; // info | success | warning | error
  final DateTime fecha;
  final bool leida;

  const AppNotificationItem({
    required this.id,
    required this.titulo,
    required this.mensaje,
    required this.tipo,
    required this.fecha,
    this.leida = false,
  });

  AppNotificationItem copyWith({bool? leida}) {
    return AppNotificationItem(
      id: id,
      titulo: titulo,
      mensaje: mensaje,
      tipo: tipo,
      fecha: fecha,
      leida: leida ?? this.leida,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'titulo': titulo,
        'mensaje': mensaje,
        'tipo': tipo,
        'fecha': fecha.toIso8601String(),
        'leida': leida,
      };

  factory AppNotificationItem.fromJson(Map<String, dynamic> json) {
    return AppNotificationItem(
      id: json['id']?.toString() ?? '',
      titulo: json['titulo']?.toString() ?? '',
      mensaje: json['mensaje']?.toString() ?? '',
      tipo: json['tipo']?.toString() ?? 'info',
      fecha: DateTime.tryParse(json['fecha']?.toString() ?? '') ?? DateTime.now(),
      leida: json['leida'] == true,
    );
  }
}

class AppErrorHistoryItem {
  final String id;
  final String origen;
  final String titulo;
  final String mensajeUsuario;
  final String detalleTecnico;
  final int codigoHttp;
  final DateTime fecha;

  const AppErrorHistoryItem({
    required this.id,
    required this.origen,
    required this.titulo,
    required this.mensajeUsuario,
    required this.detalleTecnico,
    required this.codigoHttp,
    required this.fecha,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'origen': origen,
        'titulo': titulo,
        'mensajeUsuario': mensajeUsuario,
        'detalleTecnico': detalleTecnico,
        'codigoHttp': codigoHttp,
        'fecha': fecha.toIso8601String(),
      };

  factory AppErrorHistoryItem.fromJson(Map<String, dynamic> json) {
    return AppErrorHistoryItem(
      id: json['id']?.toString() ?? '',
      origen: json['origen']?.toString() ?? 'Aplicación',
      titulo: json['titulo']?.toString() ?? 'Error',
      mensajeUsuario: json['mensajeUsuario']?.toString() ?? '',
      detalleTecnico: json['detalleTecnico']?.toString() ?? '',
      codigoHttp: json['codigoHttp'] is int
          ? json['codigoHttp'] as int
          : int.tryParse(json['codigoHttp']?.toString() ?? '0') ?? 0,
      fecha: DateTime.tryParse(json['fecha']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class NotificationProvider extends ChangeNotifier {
  static const int _maxItems = 80;

  final List<AppNotificationItem> _notificaciones = [];
  final List<AppErrorHistoryItem> _errores = [];
  StreamSubscription<Map<String, dynamic>>? _errorSub;
  bool _inicializado = false;

  NotificationProvider() {
    _errorSub = ApiClient().onApiError.listen((evento) {
      registrarError(
        origen: evento['origen']?.toString() ?? 'API Bancaria',
        titulo: evento['titulo']?.toString() ?? 'Error de comunicación',
        mensajeUsuario: evento['mensajeUsuario']?.toString() ?? 'Ocurrió un error.',
        detalleTecnico: evento['detalleTecnico']?.toString() ?? '',
        codigoHttp: evento['codigoHttp'] is int
            ? evento['codigoHttp'] as int
            : int.tryParse(evento['codigoHttp']?.toString() ?? '0') ?? 0,
      );
    });
  }

  List<AppNotificationItem> get notificaciones => List.unmodifiable(_notificaciones);
  List<AppErrorHistoryItem> get errores => List.unmodifiable(_errores);
  int get noLeidas => _notificaciones.where((n) => !n.leida).length;

  @override
  void dispose() {
    _errorSub?.cancel();
    super.dispose();
  }

  Future<void> cargarPersistidos() async {
    if (_inicializado) return;
    _inicializado = true;

    try {
      final notifRaw = await StorageService.obtenerNotificacionesJson();
      if (notifRaw != null && notifRaw.isNotEmpty) {
        final decoded = jsonDecode(notifRaw);
        if (decoded is List) {
          _notificaciones
            ..clear()
            ..addAll(
              decoded
                  .whereType<Map>()
                  .map((e) => AppNotificationItem.fromJson(Map<String, dynamic>.from(e))),
            );
        }
      }
    } catch (_) {
      // Ignorar datos corruptos locales
    }

    try {
      final errRaw = await StorageService.obtenerHistorialErroresJson();
      if (errRaw != null && errRaw.isNotEmpty) {
        final decoded = jsonDecode(errRaw);
        if (decoded is List) {
          _errores
            ..clear()
            ..addAll(
              decoded
                  .whereType<Map>()
                  .map((e) => AppErrorHistoryItem.fromJson(Map<String, dynamic>.from(e))),
            );
        }
      }
    } catch (_) {
      // Ignorar datos corruptos locales
    }

    notifyListeners();
  }

  Future<void> agregarNotificacion({
    required String titulo,
    required String mensaje,
    String tipo = 'info',
  }) async {
    final item = AppNotificationItem(
      id: "notif-${DateTime.now().microsecondsSinceEpoch}",
      titulo: titulo,
      mensaje: mensaje,
      tipo: tipo,
      fecha: DateTime.now(),
    );
    _notificaciones.insert(0, item);
    if (_notificaciones.length > _maxItems) {
      _notificaciones.removeRange(_maxItems, _notificaciones.length);
    }
    notifyListeners();
    await _persistirNotificaciones();
  }

  Future<void> registrarError({
    required String origen,
    required String titulo,
    required String mensajeUsuario,
    String detalleTecnico = '',
    int codigoHttp = 0,
    bool tambienNotificar = true,
  }) async {
    final item = AppErrorHistoryItem(
      id: "err-${DateTime.now().microsecondsSinceEpoch}",
      origen: origen,
      titulo: titulo,
      mensajeUsuario: mensajeUsuario,
      detalleTecnico: detalleTecnico,
      codigoHttp: codigoHttp,
      fecha: DateTime.now(),
    );
    _errores.insert(0, item);
    if (_errores.length > _maxItems) {
      _errores.removeRange(_maxItems, _errores.length);
    }

    if (tambienNotificar) {
      _notificaciones.insert(
        0,
        AppNotificationItem(
          id: "notif-err-${DateTime.now().microsecondsSinceEpoch}",
          titulo: titulo,
          mensaje: mensajeUsuario,
          tipo: 'error',
          fecha: DateTime.now(),
        ),
      );
      if (_notificaciones.length > _maxItems) {
        _notificaciones.removeRange(_maxItems, _notificaciones.length);
      }
      await _persistirNotificaciones();
    }

    notifyListeners();
    await _persistirErrores();
  }

  Future<void> marcarLeida(String id) async {
    final idx = _notificaciones.indexWhere((n) => n.id == id);
    if (idx < 0 || _notificaciones[idx].leida) return;
    _notificaciones[idx] = _notificaciones[idx].copyWith(leida: true);
    notifyListeners();
    await _persistirNotificaciones();
  }

  Future<void> marcarTodasLeidas() async {
    bool cambio = false;
    for (int i = 0; i < _notificaciones.length; i++) {
      if (!_notificaciones[i].leida) {
        _notificaciones[i] = _notificaciones[i].copyWith(leida: true);
        cambio = true;
      }
    }
    if (!cambio) return;
    notifyListeners();
    await _persistirNotificaciones();
  }

  Future<void> limpiarNotificaciones() async {
    _notificaciones.clear();
    notifyListeners();
    await _persistirNotificaciones();
  }

  Future<void> limpiarErrores() async {
    _errores.clear();
    notifyListeners();
    await _persistirErrores();
  }

  Future<void> _persistirNotificaciones() async {
    try {
      await StorageService.guardarNotificacionesJson(
        jsonEncode(_notificaciones.map((n) => n.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> _persistirErrores() async {
    try {
      await StorageService.guardarHistorialErroresJson(
        jsonEncode(_errores.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }
}
