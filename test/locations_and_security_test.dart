import 'dart:convert';

import 'package:banca_movil_app/core/constants/mexico_locations.dart';
import 'package:banca_movil_app/core/constants/salary_ranges.dart';
import 'package:banca_movil_app/core/utils/input_security_validator.dart';
import 'package:banca_movil_app/services/storage_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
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

    test('SingleSpaceInputFormatter evita espacios iniciales y espacios múltiples', () {
      const formatter = SingleSpaceInputFormatter();

      TextEditingValue aplicar(String prev, String next) =>
          formatter.formatEditUpdate(
            TextEditingValue(
              text: prev,
              selection: TextSelection.collapsed(offset: prev.length),
            ),
            TextEditingValue(
              text: next,
              selection: TextSelection.collapsed(offset: next.length),
            ),
          );

      expect(aplicar('', '   Ana').text, 'Ana');
      expect(aplicar('Juan', 'Juan ').text, 'Juan ');
      expect(aplicar('Juan ', 'Juan  ').text, 'Juan ');
      expect(aplicar('', 'Juan   Jesús').text, 'Juan Jesús');
    });

    test('DecimalAmountInputFormatter solo permite dígitos y hasta 2 decimales', () {
      const formatter = DecimalAmountInputFormatter();

      TextEditingValue aplicar(String prev, String next) =>
          formatter.formatEditUpdate(
            TextEditingValue(text: prev),
            TextEditingValue(text: next),
          );

      expect(aplicar('150', '150.50').text, '150.50');
      expect(aplicar('150.', '150..').text, '150.');
      expect(aplicar('150.55', '150.555').text, '150.55');
      expect(aplicar('', '.').text, '');
      expect(aplicar('12', '12a').text, '12');
    });

    test('validarSoloLetras exige entre 3 y 50 caracteres y un espacio simple entre palabras', () {
      expect(InputSecurityValidator.validarSoloLetras('Ana', 'nombre'), isNull);
      expect(InputSecurityValidator.validarSoloLetras('Juan Jesús', 'nombre'), isNull);
      expect(
        InputSecurityValidator.validarSoloLetras('María de los Ángeles', 'nombre'),
        isNull,
      );
      expect(
        InputSecurityValidator.validarSoloLetras('', 'segundo nombre', obligatorio: false),
        isNull,
      );
      expect(InputSecurityValidator.validarSoloLetras('Al', 'nombre'), isNotNull);
      expect(InputSecurityValidator.validarSoloLetras('A' * 51, 'nombre'), isNotNull);
      expect(InputSecurityValidator.validarSoloLetras('Juan   Jesús', 'nombre'), isNotNull);
      expect(InputSecurityValidator.validarSoloLetras('Juan123', 'nombre'), isNotNull);
      expect(InputSecurityValidator.validarSoloLetras('Juan@', 'nombre'), isNotNull);
    });
  });

  group('RangosSalario', () {
    test('mapea montos y devuelve etiquetas legibles por rango', () {
      expect(RangosSalario.resolverValorParaMonto(3500), 4000.0);
      expect(RangosSalario.resolverValorParaMonto(5000), 7500.0);
      expect(RangosSalario.resolverValorParaMonto(15000), 12500.0);
      expect(RangosSalario.resolverValorParaMonto(25000), 20000.0);
      expect(RangosSalario.resolverValorParaMonto(150000), 120000.0);
      expect(RangosSalario.resolverValorParaMonto(0), isNull);

      expect(RangosSalario.etiquetaDeMonto(3500), 'Menos de \$5,000 MXN');
      expect(RangosSalario.etiquetaDeMonto(150000), 'Más de \$100,000 MXN');
      expect(RangosSalario.etiquetaDeMonto(0), 'No especificado');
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

  group('StorageService biometría', () {
    test('guarda, actualiza, conserva tras cerrar sesión y elimina al desactivar', () async {
      await StorageService.desactivarBiometria();
      expect(await StorageService.esBiometriaHabilitada(), isFalse);
      expect(await StorageService.obtenerCredencialesBiometricas(), isNull);

      await StorageService.guardarConfiguracionBiometrica(
        correo: 'Usuario@Banco.com ',
        password: 'MiPassword#1',
      );
      expect(await StorageService.esBiometriaHabilitada(), isTrue);
      final creds1 = await StorageService.obtenerCredencialesBiometricas();
      expect(creds1?.correo, 'usuario@banco.com');
      expect(creds1?.password, 'MiPassword#1');

      await StorageService.actualizarSecretBiometricoSiCoincide(
        correo: 'usuario@banco.com',
        passwordNueva: 'NuevaPass#2',
      );
      final creds2 = await StorageService.obtenerCredencialesBiometricas();
      expect(creds2?.password, 'NuevaPass#2');

      await StorageService.actualizarCorreoBiometricoSiCoincide(
        correoAnterior: 'usuario@banco.com',
        correoNuevo: 'nuevo@banco.com',
      );
      final creds3 = await StorageService.obtenerCredencialesBiometricas();
      expect(creds3?.correo, 'nuevo@banco.com');

      await StorageService.limpiarSesion();
      expect(await StorageService.esBiometriaHabilitada(), isTrue);
      expect(await StorageService.obtenerCredencialesBiometricas(), isNotNull);

      await StorageService.desactivarBiometria();
      expect(await StorageService.esBiometriaHabilitada(), isFalse);
      expect(await StorageService.obtenerCredencialesBiometricas(), isNull);
    });

    test('guarda y conserva el método 2FA preferido entre sesiones', () async {
      await StorageService.guardarMetodo2faPreferido('EMAIL');
      expect(await StorageService.obtenerMetodo2faPreferido(), 'EMAIL');

      await StorageService.limpiarSesion();
      expect(await StorageService.obtenerMetodo2faPreferido(), 'EMAIL');

      await StorageService.guardarMetodo2faPreferido('TOTP');
      expect(await StorageService.obtenerMetodo2faPreferido(), 'TOTP');
    });
  });
}
