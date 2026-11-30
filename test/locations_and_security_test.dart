import 'dart:convert';
import 'dart:typed_data';

import 'package:banca_movil_app/core/constants/mexico_locations.dart';
import 'package:banca_movil_app/core/utils/input_security_validator.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;

  _StubAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);
}

ResponseBody _jsonResponse(Object data, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('InputSecurityValidator.validarCodigoPostal', () {
    test('exige 5 dígitos exactos para México', () {
      expect(InputSecurityValidator.validarCodigoPostal('06000', esMexico: true), isNull);
      expect(InputSecurityValidator.validarCodigoPostal('1234', esMexico: true), isNotNull);
      expect(InputSecurityValidator.validarCodigoPostal('M5V3L9', esMexico: true), isNotNull);
    });

    test('permite códigos postales internacionales seguros y bloquea inyecciones', () {
      expect(InputSecurityValidator.validarCodigoPostal('M5V 3L9', esMexico: false), isNull);
      expect(InputSecurityValidator.validarCodigoPostal('01001-000', esMexico: false), isNull);
      expect(InputSecurityValidator.validarCodigoPostal('90210', esMexico: false), isNull);
      expect(InputSecurityValidator.validarCodigoPostal("12';DROP", esMexico: false), isNotNull);
      expect(InputSecurityValidator.validarCodigoPostal('12', esMexico: false), isNotNull);
    });
  });

  group('InputSecurityValidator montos y referencias', () {
    test('validarMontoSeguro exige montos positivos con máximo 2 decimales', () {
      expect(InputSecurityValidator.validarMontoSeguro('150.50'), isNull);
      expect(InputSecurityValidator.validarMontoSeguro('100'), isNull);
      expect(InputSecurityValidator.validarMontoSeguro('0'), isNotNull);
      expect(InputSecurityValidator.validarMontoSeguro('-25'), isNotNull);
      expect(InputSecurityValidator.validarMontoSeguro('10.999'), isNotNull);
      expect(InputSecurityValidator.validarMontoSeguro('10; DROP'), isNotNull);
    });

    test('validarReferenciaServicio bloquea cargas SQLi/XSS y acepta referencias válidas', () {
      expect(InputSecurityValidator.validarReferenciaServicio('REF-123456'), isNull);
      expect(InputSecurityValidator.validarReferenciaServicio('CTA#001/2026'), isNull);
      expect(InputSecurityValidator.validarReferenciaServicio("1234' OR '1'='1"), isNotNull);
      expect(InputSecurityValidator.validarReferenciaServicio('<script>alert(1)</script>'), isNotNull);
      expect(InputSecurityValidator.validarReferenciaServicio('12'), isNotNull);
    });
  });

  group('MexicoLocations multi-país con API', () {
    test('consulta países, estados y ciudades para otros países vía CountriesNow', () async {
      final dio = Dio()
        ..httpClientAdapter = _StubAdapter((req) async {
          final url = req.uri.toString();
          if (url.contains('countriesnow.space/api/v0.1/countries/iso')) {
            return _jsonResponse({
              'error': false,
              'data': [
                {'name': 'Colombia', 'Iso2': 'CO', 'Iso3': 'COL'},
                {'name': 'Mexico', 'Iso2': 'MX', 'Iso3': 'MEX'},
                {'name': 'Canada', 'Iso2': 'CA', 'Iso3': 'CAN'},
              ],
            });
          }
          if (url.contains('countriesnow.space/api/v0.1/countries/states/q')) {
            expect(req.queryParameters['country'], 'Canada');
            return _jsonResponse({
              'error': false,
              'data': {
                'name': 'Canada',
                'states': [
                  {'name': 'Ontario'},
                  {'name': 'Quebec'},
                ],
              },
            });
          }
          if (url.contains('countriesnow.space/api/v0.1/countries/state/cities/q')) {
            expect(req.queryParameters['country'], 'Canada');
            expect(req.queryParameters['state'], 'Ontario');
            return _jsonResponse({
              'error': false,
              'data': ['Toronto', 'Ottawa'],
            });
          }
          return _jsonResponse({'error': true}, status: 404);
        });

      final paises = await MexicoLocations.consultarPaisesApi(dio: dio);
      expect(paises.first.iso2, 'MX');
      expect(paises.any((p) => p.nombre == 'Colombia' && p.iso2 == 'CO'), isTrue);
      expect(paises.any((p) => p.nombre == 'Canadá' && p.nombreApi == 'Canada'), isTrue);

      final estadosCanada = await MexicoLocations.consultarEstadosApi(
        pais: 'Canadá',
        iso2: 'CA',
        dio: dio,
      );
      expect(estadosCanada, ['Ontario', 'Quebec']);

      final ciudadesOntario = await MexicoLocations.consultarMunicipiosPorEstadoApi(
        'Ontario',
        pais: 'Canadá',
        iso2: 'CA',
        dio: dio,
      );
      expect(ciudadesOntario, ['Ottawa', 'Toronto']);
    });

    test('detecta estado y ciudad por código postal internacional en Zippopotam + CountriesNow', () async {
      final dio = Dio()
        ..httpClientAdapter = _StubAdapter((req) async {
          final url = req.uri.toString();
          if (url.contains('api.zippopotam.us/es/28001')) {
            return _jsonResponse({
              'country': 'Spain',
              'post code': '28001',
              'places': [
                {'place name': 'Madrid', 'state': 'Madrid'},
              ],
            });
          }
          if (url.contains('nominatim.openstreetmap.org')) {
            return _jsonResponse([]);
          }
          if (url.contains('countriesnow.space/api/v0.1/countries/states/q')) {
            return _jsonResponse({
              'error': false,
              'data': {
                'states': [
                  {'name': 'Community of Madrid'},
                  {'name': 'Catalonia'},
                ],
              },
            });
          }
          if (url.contains('countriesnow.space/api/v0.1/countries/state/cities/q')) {
            return _jsonResponse({
              'error': false,
              'data': ['Madrid', 'Alcobendas'],
            });
          }
          return _jsonResponse({}, status: 404);
        });

      final res = await MexicoLocations.consultarCodigoPostal(
        '28001',
        pais: 'España',
        iso2: 'ES',
        dio: dio,
      );

      expect(res, isNotNull);
      expect(res!.estado, 'Community of Madrid');
      expect(res.municipio, 'Madrid');
      expect(res.municipios, containsAll(['Alcobendas', 'Madrid']));
      expect(res.colonias, ['Madrid']);
    });
  });
}
