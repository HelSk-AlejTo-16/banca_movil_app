import 'package:dio/dio.dart';
import 'api_constants.dart';

class ResultadoCodigoPostal {
  final String codigoPostal;
  final String estado;
  final String? municipio;
  final List<String> municipios;
  final List<String> colonias;

  const ResultadoCodigoPostal({
    required this.codigoPostal,
    required this.estado,
    this.municipio,
    required this.municipios,
    required this.colonias,
  });
}

class PaisApiOption {
  final String nombre;
  final String nombreApi;
  final String iso2;

  const PaisApiOption({
    required this.nombre,
    required this.nombreApi,
    required this.iso2,
  });
}

/// Metadatos mínimos de identificación para consultar la API SEPOMEX y calcular la CURP.
/// Los países, estados, ciudades/municipios y colonias se consultan en vivo desde las APIs.
class EntidadFederativa {
  final int idSepomex;
  final String nombre;
  final String nombreSepomex;
  final String claveCurp;

  const EntidadFederativa({
    required this.idSepomex,
    required this.nombre,
    required this.nombreSepomex,
    required this.claveCurp,
  });
}

class MexicoLocations {
  static const List<PaisApiOption> paisesPorDefecto = [
    PaisApiOption(nombre: "México", nombreApi: "Mexico", iso2: "MX"),
    PaisApiOption(nombre: "Estados Unidos", nombreApi: "United States", iso2: "US"),
    PaisApiOption(nombre: "Canadá", nombreApi: "Canada", iso2: "CA"),
    PaisApiOption(nombre: "España", nombreApi: "Spain", iso2: "ES"),
    PaisApiOption(nombre: "Colombia", nombreApi: "Colombia", iso2: "CO"),
    PaisApiOption(nombre: "Argentina", nombreApi: "Argentina", iso2: "AR"),
    PaisApiOption(nombre: "Chile", nombreApi: "Chile", iso2: "CL"),
    PaisApiOption(nombre: "Perú", nombreApi: "Peru", iso2: "PE"),
    PaisApiOption(nombre: "Brasil", nombreApi: "Brazil", iso2: "BR"),
  ];

  static const Map<String, String> _nombresPaisEsPorIso = {
    'MX': 'México',
    'US': 'Estados Unidos',
    'CA': 'Canadá',
    'ES': 'España',
    'BR': 'Brasil',
    'PE': 'Perú',
    'PA': 'Panamá',
    'DO': 'República Dominicana',
    'DE': 'Alemania',
    'FR': 'Francia',
    'GB': 'Reino Unido',
    'IT': 'Italia',
    'PT': 'Portugal',
    'JP': 'Japón',
    'CN': 'China',
    'KR': 'Corea del Sur',
    'IN': 'India',
    'RU': 'Rusia',
    'CH': 'Suiza',
    'NL': 'Países Bajos',
    'BE': 'Bélgica',
    'SE': 'Suecia',
    'NO': 'Noruega',
    'DK': 'Dinamarca',
    'IE': 'Irlanda',
    'GR': 'Grecia',
    'PL': 'Polonia',
    'TR': 'Turquía',
    'EG': 'Egipto',
    'ZA': 'Sudáfrica',
    'NZ': 'Nueva Zelanda',
  };

  static List<String> get paises =>
      (_cachePaises.isNotEmpty ? _cachePaises : paisesPorDefecto)
          .map((p) => p.nombre)
          .toList();

  static const List<String> nacionalidades = [
    "Mexicana",
    "Alemana",
    "Argentina",
    "Australiana",
    "Belga",
    "Boliviana",
    "Brasileña",
    "Británica",
    "Canadiense",
    "Chilena",
    "China",
    "Colombiana",
    "Coreana",
    "Costarricense",
    "Cubana",
    "Dominicana",
    "Ecuatoriana",
    "Salvadoreña",
    "Española",
    "Estadounidense",
    "Francesa",
    "Guatemalteca",
    "Hondureña",
    "India",
    "Italiana",
    "Japonesa",
    "Nicaragüense",
    "Panameña",
    "Paraguaya",
    "Peruana",
    "Portuguesa",
    "Puertorriqueña",
    "Rusa",
    "Suiza",
    "Uruguaya",
    "Venezolana",
    "Otra",
  ];

  static const List<EntidadFederativa> estados = [
    EntidadFederativa(idSepomex: 1, nombre: "Aguascalientes", nombreSepomex: "Aguascalientes", claveCurp: "AS"),
    EntidadFederativa(idSepomex: 2, nombre: "Baja California", nombreSepomex: "Baja California", claveCurp: "BC"),
    EntidadFederativa(idSepomex: 3, nombre: "Baja California Sur", nombreSepomex: "Baja California Sur", claveCurp: "BS"),
    EntidadFederativa(idSepomex: 4, nombre: "Campeche", nombreSepomex: "Campeche", claveCurp: "CC"),
    EntidadFederativa(idSepomex: 7, nombre: "Chiapas", nombreSepomex: "Chiapas", claveCurp: "CS"),
    EntidadFederativa(idSepomex: 8, nombre: "Chihuahua", nombreSepomex: "Chihuahua", claveCurp: "CH"),
    EntidadFederativa(idSepomex: 9, nombre: "Ciudad de México", nombreSepomex: "Ciudad de México", claveCurp: "DF"),
    EntidadFederativa(idSepomex: 5, nombre: "Coahuila", nombreSepomex: "Coahuila de Zaragoza", claveCurp: "CL"),
    EntidadFederativa(idSepomex: 6, nombre: "Colima", nombreSepomex: "Colima", claveCurp: "CM"),
    EntidadFederativa(idSepomex: 10, nombre: "Durango", nombreSepomex: "Durango", claveCurp: "DG"),
    EntidadFederativa(idSepomex: 15, nombre: "Estado de México", nombreSepomex: "México", claveCurp: "MC"),
    EntidadFederativa(idSepomex: 11, nombre: "Guanajuato", nombreSepomex: "Guanajuato", claveCurp: "GT"),
    EntidadFederativa(idSepomex: 12, nombre: "Guerrero", nombreSepomex: "Guerrero", claveCurp: "GR"),
    EntidadFederativa(idSepomex: 13, nombre: "Hidalgo", nombreSepomex: "Hidalgo", claveCurp: "HG"),
    EntidadFederativa(idSepomex: 14, nombre: "Jalisco", nombreSepomex: "Jalisco", claveCurp: "JC"),
    EntidadFederativa(idSepomex: 16, nombre: "Michoacán", nombreSepomex: "Michoacán de Ocampo", claveCurp: "MN"),
    EntidadFederativa(idSepomex: 17, nombre: "Morelos", nombreSepomex: "Morelos", claveCurp: "MS"),
    EntidadFederativa(idSepomex: 18, nombre: "Nayarit", nombreSepomex: "Nayarit", claveCurp: "NT"),
    EntidadFederativa(idSepomex: 19, nombre: "Nuevo León", nombreSepomex: "Nuevo León", claveCurp: "NL"),
    EntidadFederativa(idSepomex: 20, nombre: "Oaxaca", nombreSepomex: "Oaxaca", claveCurp: "OC"),
    EntidadFederativa(idSepomex: 21, nombre: "Puebla", nombreSepomex: "Puebla", claveCurp: "PL"),
    EntidadFederativa(idSepomex: 22, nombre: "Querétaro", nombreSepomex: "Querétaro", claveCurp: "QT"),
    EntidadFederativa(idSepomex: 23, nombre: "Quintana Roo", nombreSepomex: "Quintana Roo", claveCurp: "QR"),
    EntidadFederativa(idSepomex: 24, nombre: "San Luis Potosí", nombreSepomex: "San Luis Potosí", claveCurp: "SP"),
    EntidadFederativa(idSepomex: 25, nombre: "Sinaloa", nombreSepomex: "Sinaloa", claveCurp: "SL"),
    EntidadFederativa(idSepomex: 26, nombre: "Sonora", nombreSepomex: "Sonora", claveCurp: "SR"),
    EntidadFederativa(idSepomex: 27, nombre: "Tabasco", nombreSepomex: "Tabasco", claveCurp: "TC"),
    EntidadFederativa(idSepomex: 28, nombre: "Tamaulipas", nombreSepomex: "Tamaulipas", claveCurp: "TS"),
    EntidadFederativa(idSepomex: 29, nombre: "Tlaxcala", nombreSepomex: "Tlaxcala", claveCurp: "TL"),
    EntidadFederativa(idSepomex: 30, nombre: "Veracruz", nombreSepomex: "Veracruz de Ignacio de la Llave", claveCurp: "VZ"),
    EntidadFederativa(idSepomex: 31, nombre: "Yucatán", nombreSepomex: "Yucatán", claveCurp: "YN"),
    EntidadFederativa(idSepomex: 32, nombre: "Zacatecas", nombreSepomex: "Zacatecas", claveCurp: "ZS"),
  ];

  static List<MapEntry<String, String>> get entidadesNacimientoCurp => [
        ...estados.map((e) => MapEntry(e.claveCurp, e.nombre)),
        const MapEntry("NE", "Nacido en el Extranjero"),
      ];

  static List<PaisApiOption> _cachePaises = [];
  static List<String> _cacheNacionalidades = [];
  static final Map<String, List<String>> _cacheEstadosPorPais = {};
  static final Map<String, List<String>> _cacheMunicipiosPorEstadoPais = {};
  static final Map<String, List<String>> _cacheColoniasPorMunicipio = {};

  static String obtenerNombreEstadoValido(String? estado) {
    if (estado != null && estado.trim().isNotEmpty) {
      final coincidencia = estados.where(
        (e) => _sinAcentos(e.nombre) == _sinAcentos(estado),
      );
      if (coincidencia.isNotEmpty) {
        return coincidencia.first.nombre;
      }
    }
    return "Ciudad de México";
  }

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

  static PaisApiOption resolverPaisOption(String pais, {String? iso2}) {
    final fuentes = _cachePaises.isNotEmpty ? _cachePaises : paisesPorDefecto;
    final isoLimpio = iso2?.trim().toUpperCase();
    if (isoLimpio != null && isoLimpio.isNotEmpty) {
      for (final p in fuentes) {
        if (p.iso2 == isoLimpio) return p;
      }
    }

    final limpio = _sinAcentos(pais);
    for (final p in fuentes) {
      if (_sinAcentos(p.nombre) == limpio || _sinAcentos(p.nombreApi) == limpio) {
        return p;
      }
    }

    if (limpio == 'mexico') {
      return paisesPorDefecto.first;
    }

    final nombre = pais.trim().isEmpty ? "México" : pais.trim();
    return PaisApiOption(
      nombre: nombre,
      nombreApi: nombre,
      iso2: isoLimpio ?? 'XX',
    );
  }

  static bool esPaisMexico(String pais, {String? iso2}) {
    final option = resolverPaisOption(pais, iso2: iso2);
    return option.iso2 == 'MX' || _sinAcentos(option.nombre) == 'mexico';
  }

  static String codigoIsoPais(String pais, {String? iso2}) {
    return resolverPaisOption(pais, iso2: iso2).iso2;
  }

  static String normalizarEstadoApi(String estadoRaw, {bool esMexico = true}) {
    final limpio = _sinAcentos(estadoRaw);
    if (limpio.isEmpty) return esMexico ? "Ciudad de México" : "";
    if (!esMexico) return estadoRaw.trim();

    const alias = <String, String>{
      'distrito federal': 'Ciudad de México',
      'ciudad de mexico': 'Ciudad de México',
      'mexico city': 'Ciudad de México',
      'cdmx': 'Ciudad de México',
      'mexico': 'Estado de México',
      'estado de mexico': 'Estado de México',
      'veracruz de ignacio de la llave': 'Veracruz',
      'michoacan de ocampo': 'Michoacán',
      'coahuila de zaragoza': 'Coahuila',
      'queretaro de arteaga': 'Querétaro',
    };

    if (alias.containsKey(limpio)) {
      return alias[limpio]!;
    }

    for (final e in estados) {
      if (_sinAcentos(e.nombre) == limpio) {
        return e.nombre;
      }
    }
    for (final e in estados) {
      if (limpio.startsWith(_sinAcentos(e.nombre))) {
        return e.nombre;
      }
    }

    return estadoRaw.trim();
  }

  static EntidadFederativa? _buscarEntidad(String nombreEstado) {
    final limpio = _sinAcentos(nombreEstado);
    for (final e in estados) {
      if (_sinAcentos(e.nombre) == limpio ||
          _sinAcentos(e.nombreSepomex) == limpio) {
        return e;
      }
    }
    return null;
  }

  static Dio _crearClienteGeo() {
    return Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 7),
        receiveTimeout: const Duration(seconds: 10),
        validateStatus: (status) => status != null && status < 500,
      ),
    );
  }

  /// Obtiene el catálogo completo de países desde la API CountriesNow.
  static Future<List<PaisApiOption>> consultarPaisesApi({Dio? dio}) async {
    if (_cachePaises.isNotEmpty) {
      return [..._cachePaises];
    }

    final client = dio ?? _crearClienteGeo();
    try {
      final response = await client.get(
        'https://countriesnow.space/api/v0.1/countries/iso',
      );
      if (response.statusCode == 200 && response.data is Map) {
        final data = Map<String, dynamic>.from(response.data as Map);
        final rawList =
            data['data'] is List ? (data['data'] as List) : const <dynamic>[];
        final lista = <PaisApiOption>[];
        final vistosIso = <String>{};

        for (final item in rawList) {
          if (item is Map) {
            final nombreApi = item['name']?.toString().trim() ?? '';
            final iso2 = item['Iso2']?.toString().trim().toUpperCase() ?? '';
            if (nombreApi.isEmpty || iso2.isEmpty || !vistosIso.add(iso2)) {
              continue;
            }
            final nombreVisible = _nombresPaisEsPorIso[iso2] ?? nombreApi;
            lista.add(
              PaisApiOption(
                nombre: nombreVisible,
                nombreApi: nombreApi,
                iso2: iso2,
              ),
            );
          }
        }

        if (lista.isNotEmpty) {
          lista.sort((a, b) {
            if (a.iso2 == 'MX') return -1;
            if (b.iso2 == 'MX') return 1;
            return _sinAcentos(a.nombre).compareTo(_sinAcentos(b.nombre));
          });
          _cachePaises = lista;
          return [...lista];
        }
      }
    } catch (_) {
      // Fallback al catálogo mínimo si no hay red
    }

    return [...paisesPorDefecto];
  }

  /// Obtiene el catálogo completo de nacionalidades desde la API (`/catalogos/nacionalidades`).
  static Future<List<String>> consultarNacionalidadesApi({Dio? dio}) async {
    if (_cacheNacionalidades.isNotEmpty) {
      return [..._cacheNacionalidades];
    }

    final client = dio ?? _crearClienteGeo();
    try {
      final url = '${ApiConstants.baseUrl}${ApiConstants.catalogoNacionalidades}';
      final response = await client.get(url);
      if (response.statusCode == 200 && response.data is Map) {
        final data = Map<String, dynamic>.from(response.data as Map);
        final raw = data['datos'];
        if (raw is List) {
          final lista = raw
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList();
          if (lista.isNotEmpty) {
            _cacheNacionalidades = lista;
            return [...lista];
          }
        }
      }
    } catch (_) {
      // Fallback al listado base si no hay conectividad con el API
    }

    return [...nacionalidades];
  }

  /// Obtiene estados/provincias del país seleccionado (SEPOMEX para México, CountriesNow para el resto del mundo).
  static Future<List<String>> consultarEstadosApi({
    String pais = "México",
    String? iso2,
    Dio? dio,
  }) async {
    final paisOption = resolverPaisOption(pais, iso2: iso2);
    final esMx = esPaisMexico(paisOption.nombre, iso2: paisOption.iso2);
    final cacheKey = esMx ? 'MX' : _sinAcentos(paisOption.nombreApi);

    final enCache = _cacheEstadosPorPais[cacheKey];
    if (enCache != null && enCache.isNotEmpty) {
      return [...enCache];
    }

    final client = dio ?? _crearClienteGeo();

    if (esMx) {
      try {
        final response = await client.get(
          'https://sepomex.kurenn.dev/api/v1/states',
          queryParameters: {'per_page': 50},
        );
        if (response.statusCode == 200 && response.data is Map) {
          final data = Map<String, dynamic>.from(response.data as Map);
          final rawList = data['states'] is List
              ? (data['states'] as List)
              : const <dynamic>[];
          final lista = <String>[];
          final vistos = <String>{};

          for (final item in rawList) {
            if (item is Map) {
              final rawName = item['name']?.toString().trim() ?? '';
              if (rawName.isEmpty) continue;
              final normalizado = normalizarEstadoApi(rawName);
              if (vistos.add(_sinAcentos(normalizado))) {
                lista.add(normalizado);
              }
            }
          }

          if (lista.isNotEmpty) {
            lista.sort((a, b) => _sinAcentos(a).compareTo(_sinAcentos(b)));
            _cacheEstadosPorPais[cacheKey] = lista;
            return [...lista];
          }
        }
      } catch (_) {
        // Fallback a CountriesNow / estados locales
      }
    }

    try {
      final response = await client.get(
        'https://countriesnow.space/api/v0.1/countries/states/q',
        queryParameters: {'country': paisOption.nombreApi},
      );
      if (response.statusCode == 200 && response.data is Map) {
        final body = Map<String, dynamic>.from(response.data as Map);
        final rawData = body['data'];
        if (rawData is Map && rawData['states'] is List) {
          final rawStates = rawData['states'] as List;
          final lista = <String>[];
          final vistos = <String>{};

          for (final item in rawStates) {
            if (item is Map) {
              final rawName = item['name']?.toString().trim() ?? '';
              if (rawName.isEmpty) continue;
              final nombre =
                  esMx ? normalizarEstadoApi(rawName) : rawName;
              if (vistos.add(_sinAcentos(nombre))) {
                lista.add(nombre);
              }
            }
          }

          if (lista.isNotEmpty) {
            lista.sort((a, b) => _sinAcentos(a).compareTo(_sinAcentos(b)));
            _cacheEstadosPorPais[cacheKey] = lista;
            return [...lista];
          }
        }
      }
    } catch (_) {
      // Fallback abajo si aplica
    }

    if (esMx) {
      return estados.map((e) => e.nombre).toList();
    }
    return const <String>[];
  }

  /// Obtiene ciudades o municipios del estado seleccionado desde SEPOMEX (México) o CountriesNow (multi-país).
  static Future<List<String>> consultarMunicipiosPorEstadoApi(
    String nombreEstado, {
    String pais = "México",
    String? iso2,
    Dio? dio,
  }) async {
    if (nombreEstado.trim().isEmpty) {
      return const <String>[];
    }

    final paisOption = resolverPaisOption(pais, iso2: iso2);
    final esMx = esPaisMexico(paisOption.nombre, iso2: paisOption.iso2);
    final cacheKey = '${_sinAcentos(paisOption.nombreApi)}|${_sinAcentos(nombreEstado)}';

    final enCache = _cacheMunicipiosPorEstadoPais[cacheKey];
    if (enCache != null && enCache.isNotEmpty) {
      return [...enCache];
    }

    final client = dio ?? _crearClienteGeo();

    if (esMx) {
      final entidad = _buscarEntidad(nombreEstado);
      if (entidad != null) {
        try {
          final response = await client.get(
            'https://sepomex.kurenn.dev/api/v1/states/${entidad.idSepomex}/municipalities',
          );
          if (response.statusCode == 200 && response.data is Map) {
            final data = Map<String, dynamic>.from(response.data as Map);
            final rawList = data['municipalities'] is List
                ? (data['municipalities'] as List)
                : const <dynamic>[];
            final municipios = <String>[];
            final vistos = <String>{};

            for (final item in rawList) {
              if (item is Map) {
                final nombre = item['name']?.toString().trim() ?? '';
                if (nombre.isNotEmpty && vistos.add(_sinAcentos(nombre))) {
                  municipios.add(nombre);
                }
              }
            }

            if (municipios.isNotEmpty) {
              municipios.sort((a, b) => _sinAcentos(a).compareTo(_sinAcentos(b)));
              _cacheMunicipiosPorEstadoPais[cacheKey] = municipios;
              return [...municipios];
            }
          }
        } catch (_) {
          // Fallback a CountriesNow
        }
      }
    }

    try {
      final estadoQuery = _resolverEstadoCountriesNow(nombreEstado, esMx: esMx);
      final response = await client.get(
        'https://countriesnow.space/api/v0.1/countries/state/cities/q',
        queryParameters: {
          'country': paisOption.nombreApi,
          'state': estadoQuery,
        },
      );
      if (response.statusCode == 200 && response.data is Map) {
        final body = Map<String, dynamic>.from(response.data as Map);
        final rawList =
            body['data'] is List ? (body['data'] as List) : const <dynamic>[];
        final ciudades = <String>[];
        final vistos = <String>{};

        for (final item in rawList) {
          final nombre = item?.toString().trim() ?? '';
          if (nombre.isNotEmpty && vistos.add(_sinAcentos(nombre))) {
            ciudades.add(nombre);
          }
        }

        if (ciudades.isNotEmpty) {
          ciudades.sort((a, b) => _sinAcentos(a).compareTo(_sinAcentos(b)));
          _cacheMunicipiosPorEstadoPais[cacheKey] = ciudades;
          return [...ciudades];
        }
      }
    } catch (_) {
      return const <String>[];
    }

    return const <String>[];
  }

  static String _resolverEstadoCountriesNow(String nombreEstado, {required bool esMx}) {
    final limpio = nombreEstado.trim();
    if (!esMx) return limpio;
    if (_sinAcentos(limpio) == 'ciudad de mexico') return 'Mexico City';
    if (_sinAcentos(limpio) == 'estado de mexico') return 'México';
    return limpio;
  }

  /// Obtiene todas las colonias oficiales del municipio seleccionado en México desde la API SEPOMEX.
  static Future<List<String>> consultarColoniasPorMunicipioApi(
    String nombreEstado,
    String nombreMunicipio, {
    String pais = "México",
    String? iso2,
    Dio? dio,
  }) async {
    if (!esPaisMexico(pais, iso2: iso2)) {
      return const <String>[];
    }

    final entidad = _buscarEntidad(nombreEstado);
    if (entidad == null || nombreMunicipio.trim().isEmpty) {
      return const <String>[];
    }

    final claveCache = '${_sinAcentos(entidad.nombre)}|${_sinAcentos(nombreMunicipio)}';
    final enCache = _cacheColoniasPorMunicipio[claveCache];
    if (enCache != null && enCache.isNotEmpty) {
      return [...enCache];
    }

    final client = dio ?? _crearClienteGeo();
    try {
      final firstResp = await client.get(
        'https://sepomex.kurenn.dev/api/v1/zip_codes',
        queryParameters: {
          'state': entidad.nombreSepomex,
          'city': nombreMunicipio.trim(),
          'per_page': 200,
          'page': 1,
        },
      );

      if (firstResp.statusCode == 200 && firstResp.data is Map) {
        final firstData = Map<String, dynamic>.from(firstResp.data as Map);
        final allRows = <Map<String, dynamic>>[];

        void agregarFilas(Map<String, dynamic> pageData) {
          final rows = pageData['zip_codes'];
          if (rows is List) {
            for (final item in rows) {
              if (item is Map) {
                allRows.add(Map<String, dynamic>.from(item));
              }
            }
          }
        }

        agregarFilas(firstData);

        int totalPages = 1;
        final meta = firstData['meta'];
        if (meta is Map && meta['pagination'] is Map) {
          final tp = meta['pagination']['total_pages'];
          if (tp is int && tp > 1) {
            totalPages = tp > 3 ? 3 : tp;
          }
        }

        if (totalPages > 1) {
          final peticiones = <Future<Response<dynamic>>>[];
          for (int p = 2; p <= totalPages; p++) {
            peticiones.add(
              client.get(
                'https://sepomex.kurenn.dev/api/v1/zip_codes',
                queryParameters: {
                  'state': entidad.nombreSepomex,
                  'city': nombreMunicipio.trim(),
                  'per_page': 200,
                  'page': p,
                },
              ),
            );
          }
          final extraResps = await Future.wait(peticiones);
          for (final r in extraResps) {
            if (r.statusCode == 200 && r.data is Map) {
              agregarFilas(Map<String, dynamic>.from(r.data as Map));
            }
          }
        }

        final munNorm = _sinAcentos(nombreMunicipio);
        final estNorm = _sinAcentos(entidad.nombreSepomex);
        final estAltNorm = _sinAcentos(entidad.nombre);

        final filtradas = <String>[];
        final respaldoGeneral = <String>[];
        final vistasFiltradas = <String>{};
        final vistasGeneral = <String>{};

        for (final row in allRows) {
          final col = row['d_asenta']?.toString().trim() ?? '';
          if (col.isEmpty) continue;

          final dEst = _sinAcentos(row['d_estado']?.toString() ?? '');
          final coincideEstado =
              dEst.isEmpty || dEst == estNorm || dEst == estAltNorm;
          if (!coincideEstado) continue;

          if (vistasGeneral.add(_sinAcentos(col))) {
            respaldoGeneral.add(col);
          }

          final dMnpio = _sinAcentos(row['d_mnpio']?.toString() ?? '');
          if (dMnpio == munNorm && vistasFiltradas.add(_sinAcentos(col))) {
            filtradas.add(col);
          }
        }

        final resultado = filtradas.isNotEmpty ? filtradas : respaldoGeneral;
        if (resultado.isNotEmpty) {
          resultado.sort((a, b) => _sinAcentos(a).compareTo(_sinAcentos(b)));
          _cacheColoniasPorMunicipio[claveCache] = resultado;
          return [...resultado];
        }
      }
    } catch (_) {
      return const <String>[];
    }

    return const <String>[];
  }

  static Future<String?> _consultarMunicipioNominatim(
    String cpLimpio,
    String isoPais,
    Dio client,
  ) async {
    try {
      final response = await client.get(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'format': 'json',
          'postalcode': cpLimpio,
          'country': isoPais,
          'addressdetails': '1',
        },
      );

      if (response.statusCode == 200 && response.data is List) {
        final resultados = response.data as List;
        if (resultados.isNotEmpty && resultados.first is Map) {
          final primero = Map<String, dynamic>.from(resultados.first as Map);
          final rawAddress = primero['address'];
          if (rawAddress is Map) {
            final address = Map<String, dynamic>.from(rawAddress);
            for (final key in [
              'borough',
              'county',
              'municipality',
              'city_district',
              'city',
              'town',
            ]) {
              final val = address[key]?.toString().trim() ?? '';
              if (val.isNotEmpty) {
                return val;
              }
            }
          }
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  static String _emparejarEstadoCatalogo(String estadoRaw, List<String> catalogo) {
    final limpio = _sinAcentos(estadoRaw);
    if (limpio.isEmpty) return '';
    for (final item in catalogo) {
      if (_sinAcentos(item) == limpio) return item;
    }
    for (final item in catalogo) {
      final itemNorm = _sinAcentos(item);
      if (itemNorm.contains(limpio) || limpio.contains(itemNorm)) {
        return item;
      }
    }
    return estadoRaw.trim();
  }

  /// Consulta estado, ciudad/municipio y colonias por Código Postal (SEPOMEX en México, Zippopotam.us + Nominatim internacional).
  static Future<ResultadoCodigoPostal?> consultarCodigoPostal(
    String cp, {
    String pais = "México",
    String? iso2,
    Dio? dio,
  }) async {
    final limpio = cp.trim();
    final paisOption = resolverPaisOption(pais, iso2: iso2);
    final iso = paisOption.iso2.toUpperCase();
    final esMx = iso == 'MX';

    if (esMx && !RegExp(r'^\d{5}$').hasMatch(limpio)) {
      return null;
    }
    if (!esMx &&
        !RegExp(r'^[A-Za-z0-9][A-Za-z0-9 -]{1,10}[A-Za-z0-9]$').hasMatch(limpio)) {
      return null;
    }

    final client = dio ?? _crearClienteGeo();

    if (esMx) {
      try {
        final response = await client.get(
          'https://sepomex.kurenn.dev/api/v1/zip_codes',
          queryParameters: {
            'zip_code': limpio,
            'per_page': 200,
          },
        );
        if (response.statusCode == 200 && response.data is Map) {
          final data = Map<String, dynamic>.from(response.data as Map);
          final rows =
              data['zip_codes'] is List ? (data['zip_codes'] as List) : const <dynamic>[];

          final coloniasCp = <String>[];
          final vistasCol = <String>{};
          String primerEstado = '';
          String primerMnpio = '';

          for (final item in rows) {
            if (item is Map) {
              final row = Map<String, dynamic>.from(item);
              final dCodigo = row['d_codigo']?.toString().trim() ?? '';
              if (dCodigo.isNotEmpty && dCodigo != limpio) continue;

              if (primerEstado.isEmpty) {
                primerEstado = row['d_estado']?.toString().trim() ?? '';
              }
              if (primerMnpio.isEmpty) {
                primerMnpio = row['d_mnpio']?.toString().trim() ?? '';
              }
              final col = row['d_asenta']?.toString().trim() ?? '';
              if (col.isNotEmpty && vistasCol.add(_sinAcentos(col))) {
                coloniasCp.add(col);
              }
            }
          }

          if (coloniasCp.isNotEmpty) {
            coloniasCp.sort((a, b) => _sinAcentos(a).compareTo(_sinAcentos(b)));
            final estadoNormalizado = normalizarEstadoApi(primerEstado);
            final municipiosEstado = [
              ...await consultarMunicipiosPorEstadoApi(
                estadoNormalizado,
                pais: paisOption.nombre,
                iso2: iso,
                dio: client,
              ),
            ];

            String? municipioSeleccionado;
            if (primerMnpio.isNotEmpty) {
              final existente = municipiosEstado.where(
                (m) => _sinAcentos(m) == _sinAcentos(primerMnpio),
              );
              if (existente.isNotEmpty) {
                municipioSeleccionado = existente.first;
              } else {
                municipiosEstado.insert(0, primerMnpio);
                municipioSeleccionado = primerMnpio;
              }
            } else if (municipiosEstado.isNotEmpty) {
              municipioSeleccionado = municipiosEstado.first;
            }

            return ResultadoCodigoPostal(
              codigoPostal: limpio,
              estado: estadoNormalizado,
              municipio: municipioSeleccionado,
              municipios: municipiosEstado,
              colonias: coloniasCp,
            );
          }
        }
      } catch (_) {
        // Continúa al fallback Zippopotam + Nominatim
      }
    }

    if (iso == 'XX') return null;

    try {
      String cpZippo = limpio;
      if (iso == 'CA' && limpio.length >= 3) {
        cpZippo = limpio.replaceAll(' ', '').substring(0, 3).toUpperCase();
      } else if (iso == 'GB' && limpio.contains(' ')) {
        cpZippo = limpio.split(' ').first.toUpperCase();
      }

      final respuestas = await Future.wait<dynamic>([
        client.get('https://api.zippopotam.us/${iso.toLowerCase()}/${Uri.encodeComponent(cpZippo)}'),
        _consultarMunicipioNominatim(limpio, iso, client),
      ]);

      final response = respuestas[0] as Response<dynamic>;
      final municipioDetectadoRaw = respuestas[1] as String?;

      if (response.statusCode == 200 && response.data is Map) {
        final data = Map<String, dynamic>.from(response.data as Map);
        final places =
            data['places'] is List ? (data['places'] as List) : const <dynamic>[];
        if (places.isEmpty) return null;

        final colonias = <String>[];
        final vistas = <String>{};
        String primerEstado = '';

        for (final item in places) {
          if (item is Map) {
            final placeMap = Map<String, dynamic>.from(item);
            if (primerEstado.isEmpty) {
              primerEstado = placeMap['state']?.toString().trim() ?? '';
            }
            final nombreColonia =
                placeMap['place name']?.toString().trim() ?? '';
            if (nombreColonia.isNotEmpty && vistas.add(_sinAcentos(nombreColonia))) {
              colonias.add(nombreColonia);
            }
          }
        }

        if (colonias.isEmpty) return null;

        final estadosCatalogo = await consultarEstadosApi(
          pais: paisOption.nombre,
          iso2: iso,
          dio: client,
        );
        final estadoNormalizado = esMx
            ? normalizarEstadoApi(primerEstado)
            : _emparejarEstadoCatalogo(primerEstado, estadosCatalogo);

        final municipiosEstado = estadoNormalizado.isNotEmpty
            ? [
                ...await consultarMunicipiosPorEstadoApi(
                  estadoNormalizado,
                  pais: paisOption.nombre,
                  iso2: iso,
                  dio: client,
                ),
              ]
            : <String>[];
        String? municipioSeleccionado;

        final candidatoCiudad = (municipioDetectadoRaw != null &&
                municipioDetectadoRaw.trim().isNotEmpty)
            ? municipioDetectadoRaw.trim()
            : colonias.first;

        final existente = municipiosEstado.where(
          (m) => _sinAcentos(m) == _sinAcentos(candidatoCiudad),
        );
        if (existente.isNotEmpty) {
          municipioSeleccionado = existente.first;
        } else {
          municipiosEstado.insert(0, candidatoCiudad);
          municipioSeleccionado = candidatoCiudad;
        }

        return ResultadoCodigoPostal(
          codigoPostal: limpio,
          estado: estadoNormalizado,
          municipio: municipioSeleccionado,
          municipios: municipiosEstado,
          colonias: colonias,
        );
      }
    } catch (_) {
      return null;
    }

    return null;
  }
}
