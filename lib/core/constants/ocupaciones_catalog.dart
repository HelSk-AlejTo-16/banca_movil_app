import 'package:dio/dio.dart';
import '../../services/api_client.dart';
import 'api_constants.dart';

/// Catálogo de ocupaciones en español consumido desde la API del backend
/// (`/catalogos/ocupaciones`), con respaldo local basado en SINCO/INEGI.
class OcupacionesCatalog {
  OcupacionesCatalog._();

  static const String otra = "Otra ocupación";
  static List<String> _cacheApi = [];

  static Future<List<String>> consultarOcupacionesApi({Dio? dio}) async {
    if (_cacheApi.isNotEmpty) {
      return [..._cacheApi];
    }

    final client = dio ?? ApiClient().dio;
    try {
      final response = await client.get(ApiConstants.catalogoOcupaciones);
      if (response.statusCode == 200 && response.data is Map) {
        final data = Map<String, dynamic>.from(response.data as Map);
        final raw = data['datos'];
        if (raw is List) {
          final lista = raw
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList();
          if (lista.isNotEmpty) {
            _cacheApi = lista;
            return [...lista];
          }
        }
      }
    } catch (_) {
      // Respaldo al catálogo local si no hay conectividad con el API
    }

    return [...todas];
  }

  static const List<String> todas = [
    "Abogado/a",
    "Actor / Actriz",
    "Administrador/a de empresas",
    "Agente de ventas",
    "Agente de seguros",
    "Agricultor/a",
    "Albañil",
    "Analista de datos",
    "Analista financiero/a",
    "Arquitecto/a",
    "Artesano/a",
    "Asistente administrativo/a",
    "Auxiliar contable",
    "Bibliotecario/a",
    "Biólogo/a",
    "Cajero/a",
    "Camarero/a / Mesero/a",
    "Carpintero/a",
    "Chofer / Conductor/a",
    "Cocinero/a / Chef",
    "Comerciante",
    "Contador/a",
    "Controlador/a de calidad",
    "Coordinador/a de proyectos",
    "Cosmetólogo/a / Estilista",
    "Dentista / Odontólogo/a",
    "Desarrollador/a de software",
    "Diseñador/a gráfico/a",
    "Diseñador/a industrial",
    "Docente de educación básica",
    "Docente de educación media superior",
    "Docente universitario/a",
    "Ejecutivo/a de cuenta",
    "Electricista",
    "Empleado/a de mostrador",
    "Empleado/a de limpieza",
    "Enfermero/a",
    "Escritor/a",
    "Estudiante",
    "Farmacéutico/a",
    "Fisioterapeuta",
    "Fotógrafo/a",
    "Gerente general",
    "Gerente de ventas",
    "Guardia de seguridad",
    "Hogar (ama de casa / amo de casa)",
    "Informático/a / Técnico/a en sistemas",
    "Ingeniero/a civil",
    "Ingeniero/a en computación",
    "Ingeniero/a eléctrico/a",
    "Ingeniero/a industrial",
    "Ingeniero/a mecánico/a",
    "Ingeniero/a químico/a",
    "Investigador/a científico/a",
    "Jardinero/a",
    "Jubilado/a / Pensionado/a",
    "Locutor/a",
    "Maestro/a de obra",
    "Mecánico/a automotriz",
    "Médico/a general",
    "Médico/a especialista",
    "Mensajero/a / Repartidor/a",
    "Mercadólogo/a",
    "Militar",
    "Mesero/a",
    "Músico/a",
    "Notario/a",
    "Nutriólogo/a",
    "Obrero/a",
    "Operador/a de maquinaria",
    "Panadero/a",
    "Peluquero/a",
    "Periodista",
    "Pintor/a",
    "Plomero/a",
    "Policía",
    "Profesional independiente",
    "Programador/a",
    "Psicólogo/a",
    "Recepcionista",
    "Representante de atención a clientes",
    "Servidor/a público/a",
    "Soldador/a",
    "Supervisor/a de producción",
    "Taxista",
    "Técnico/a en electrónica",
    "Técnico/a en mantenimiento",
    "Trabajador/a social",
    "Trabajador/a de la construcción",
    "Trabajador/a del campo",
    "Traductor/a",
    "Transportista",
    "Veterinario/a",
    "Vendedor/a ambulante",
    "Vendedor/a de comercio",
    otra,
  ];
}
