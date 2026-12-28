import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:vive_santander_movil/rutas.dart';
import 'package:vive_santander_movil/util.dart';

void main() {
  test('distanciaRuta y duracionRuta formatean el recorrido', () {
    expect(distanciaRuta(850), '850 m');
    expect(distanciaRuta(12400), '12.4 km');
    expect(duracionRuta(40), '1 min');
    expect(duracionRuta(24 * 60), '24 min');
    expect(duracionRuta(60 * 60), '1 h');
    expect(duracionRuta(80 * 60), '1 h 20 min');
  });

  test('rutaDesdeOsrm interpreta la respuesta de OSRM', () {
    final ruta = rutaDesdeOsrm(
      {
        'code': 'Ok',
        'routes': [
          {
            'distance': 1105.9,
            'duration': 139.8,
            'geometry': {
              'type': 'LineString',
              'coordinates': [
                [-73.119812, 7.119335],
                [-73.119662, 7.119384],
                [-73.1227, 7.1259],
              ],
            },
          },
        ],
      },
      origen: const LatLng(7.1193, -73.1198),
      destino: const LatLng(7.1259, -73.1227),
      etiquetaOrigen: 'Tu ubicación actual',
    );
    expect(ruta.puntos, hasLength(3));
    expect(ruta.puntos.first.latitude, closeTo(7.119335, 1e-6));
    expect(ruta.puntos.first.longitude, closeTo(-73.119812, 1e-6));
    expect(ruta.distanciaMetros, 1105.9);
    expect(ruta.duracionSegundos, 139.8);
    expect(ruta.etiquetaOrigen, 'Tu ubicación actual');
  });

  test('rutaDesdeOsrm avisa cuando no hay ruta', () {
    expect(
      () => rutaDesdeOsrm(
        {'code': 'NoRoute', 'routes': []},
        origen: const LatLng(7.1193, -73.1198),
        destino: const LatLng(7.1259, -73.1227),
        etiquetaOrigen: 'Origen',
      ),
      throwsA(isA<RutaError>()),
    );
  });

  test('rutaDesdeOsrm adapta el mensaje cuando el destino es un lugar turístico', () {
    expect(
      () => rutaDesdeOsrm(
        {'code': 'NoRoute', 'routes': []},
        origen: const LatLng(6.63, -73.22),
        destino: const LatLng(6.6361, -73.2236),
        etiquetaOrigen: 'Origen',
        destinoTexto: 'el lugar turístico',
      ),
      throwsA(
        isA<RutaError>().having((e) => e.mensaje, 'mensaje', 'No se encontró una ruta por carretera hasta el lugar turístico.'),
      ),
    );
    expect(
      () => rutaDesdeOsrm(
        {'code': 'Ok', 'routes': []},
        origen: const LatLng(6.63, -73.22),
        destino: const LatLng(6.6361, -73.2236),
        etiquetaOrigen: 'Origen',
        destinoTexto: 'el lugar turístico',
      ),
      throwsA(
        isA<RutaError>().having((e) => e.mensaje, 'mensaje', 'No se encontró una ruta por carretera hasta el lugar turístico.'),
      ),
    );
  });
}
