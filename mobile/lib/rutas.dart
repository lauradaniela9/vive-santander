import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

const _agente = 'co.edu.uts.vive_santander_movil';
const _tiempoLimite = Duration(seconds: 25);

class RutaError implements Exception {
  RutaError(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

class Lugar {
  const Lugar({required this.nombre, required this.direccion, required this.punto});

  final String nombre;
  final String direccion;
  final LatLng punto;
}

class Ruta {
  const Ruta({
    required this.origen,
    required this.destino,
    required this.puntos,
    required this.distanciaMetros,
    required this.duracionSegundos,
    required this.etiquetaOrigen,
  });

  final LatLng origen;
  final LatLng destino;
  final List<LatLng> puntos;
  final double distanciaMetros;
  final double duracionSegundos;
  final String etiquetaOrigen;
}

double? _numero(dynamic valor) {
  if (valor is num) return valor.toDouble();
  return double.tryParse('$valor');
}

String _nombreCorto(String direccion) {
  final partes = direccion.split(',').map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
  if (partes.isEmpty) return direccion;
  if (partes.length == 1) return partes.first;
  return '${partes[0]}, ${partes[1]}';
}

Future<dynamic> _consultar(Uri uri, String errorConexion, String errorServicio, String errorRespuesta) async {
  late final http.Response respuesta;
  try {
    respuesta = await http.get(uri, headers: const {'User-Agent': _agente, 'Accept': 'application/json'}).timeout(_tiempoLimite);
  } catch (_) {
    throw RutaError(errorConexion);
  }
  if (respuesta.statusCode != 200) {
    throw RutaError(errorServicio);
  }
  try {
    return jsonDecode(utf8.decode(respuesta.bodyBytes));
  } catch (_) {
    throw RutaError(errorRespuesta);
  }
}

Future<List<Lugar>> buscarLugares(String consulta) async {
  final texto = consulta.trim();
  if (texto.isEmpty) return const [];
  final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
    'format': 'jsonv2',
    'q': texto,
    'limit': '5',
    'countrycodes': 'co',
    'accept-language': 'es',
    'viewbox': '-74.6,8.6,-71.9,5.6',
    'bounded': '0',
  });
  final datos = await _consultar(
    uri,
    'No se pudo buscar la dirección. Revisa tu conexión e inténtalo de nuevo.',
    'El buscador de direcciones no está disponible en este momento.',
    'El buscador de direcciones devolvió una respuesta inesperada.',
  );
  if (datos is! List) return const [];
  final lugares = <Lugar>[];
  for (final item in datos) {
    if (item is! Map) continue;
    final lat = _numero(item['lat']);
    final lng = _numero(item['lon']);
    if (lat == null || lng == null) continue;
    final direccion = '${item['display_name'] ?? ''}'.trim();
    if (direccion.isEmpty) continue;
    lugares.add(Lugar(nombre: _nombreCorto(direccion), direccion: direccion, punto: LatLng(lat, lng)));
  }
  return lugares;
}

typedef CalculadoraRuta = Future<Ruta> Function({
  required LatLng origen,
  required LatLng destino,
  required String etiquetaOrigen,
  required String destinoTexto,
});

Future<Ruta> calcularRuta({
  required LatLng origen,
  required LatLng destino,
  required String etiquetaOrigen,
  String destinoTexto = 'el evento',
}) async {
  final coordenadas = '${origen.longitude},${origen.latitude};${destino.longitude},${destino.latitude}';
  final uri = Uri.https('router.project-osrm.org', '/route/v1/driving/$coordenadas', {
    'overview': 'full',
    'geometries': 'geojson',
    'steps': 'false',
    'alternatives': 'false',
  });
  final datos = await _consultar(
    uri,
    'No se pudo calcular el recorrido. Revisa tu conexión e inténtalo de nuevo.',
    'El servicio de rutas no está disponible en este momento.',
    'El servicio de rutas devolvió una respuesta inesperada.',
  );
  return rutaDesdeOsrm(
    datos,
    origen: origen,
    destino: destino,
    etiquetaOrigen: etiquetaOrigen,
    destinoTexto: destinoTexto,
  );
}

Future<Ruta> calcularRutaConTexto({
  required LatLng origen,
  required LatLng destino,
  required String etiquetaOrigen,
  required String destinoTexto,
}) =>
    calcularRuta(origen: origen, destino: destino, etiquetaOrigen: etiquetaOrigen, destinoTexto: destinoTexto);

Ruta rutaDesdeOsrm(
  dynamic datos, {
  required LatLng origen,
  required LatLng destino,
  required String etiquetaOrigen,
  String destinoTexto = 'el evento',
}) {
  if (datos is! Map || datos['code'] != 'Ok') {
    throw RutaError('No se encontró una ruta por carretera hasta $destinoTexto.');
  }
  final rutas = datos['routes'];
  if (rutas is! List || rutas.isEmpty || rutas.first is! Map) {
    throw RutaError('No se encontró una ruta por carretera hasta $destinoTexto.');
  }
  final primera = rutas.first as Map;
  final geometria = primera['geometry'];
  final coordenadas = geometria is Map ? geometria['coordinates'] : null;
  if (coordenadas is! List) {
    throw RutaError('No se pudo dibujar el recorrido hasta $destinoTexto.');
  }
  final puntos = <LatLng>[];
  for (final par in coordenadas) {
    if (par is! List || par.length < 2) continue;
    final lng = _numero(par[0]);
    final lat = _numero(par[1]);
    if (lng == null || lat == null) continue;
    puntos.add(LatLng(lat, lng));
  }
  if (puntos.length < 2) {
    throw RutaError('No se pudo dibujar el recorrido hasta $destinoTexto.');
  }
  return Ruta(
    origen: origen,
    destino: destino,
    puntos: puntos,
    distanciaMetros: _numero(primera['distance']) ?? 0,
    duracionSegundos: _numero(primera['duration']) ?? 0,
    etiquetaOrigen: etiquetaOrigen,
  );
}
