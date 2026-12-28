import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:latlong2/latlong.dart';
import 'package:vive_santander_movil/api.dart';
import 'package:vive_santander_movil/main.dart';
import 'package:vive_santander_movil/pantallas/como_llegar.dart';
import 'package:vive_santander_movil/pantallas/lugar.dart';
import 'package:vive_santander_movil/rutas.dart';

class _GeolocadorFalso extends GeolocatorPlatform {
  _GeolocadorFalso(this.posicion);

  Position posicion;
  final cambios = StreamController<Position>.broadcast();

  @override
  Future<LocationPermission> checkPermission() async => LocationPermission.whileInUse;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<Position> getCurrentPosition({LocationSettings? locationSettings}) async => posicion;

  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) => cambios.stream;
}

Position _pos(double lat, double lng) => Position(
      latitude: lat,
      longitude: lng,
      timestamp: DateTime(2026, 12, 27, 10),
      accuracy: 5,
      altitude: 900,
      altitudeAccuracy: 5,
      heading: 0,
      headingAccuracy: 5,
      speed: 0,
      speedAccuracy: 1,
    );

LugarTuristico _lugar() => LugarTuristico.desdeJson({
      'id': 3,
      'nombre': 'Centro histórico de Barichara',
      'descripcion': 'Pueblo Patrimonio de Colombia.',
      'municipio': 'Barichara',
      'tematica': 'patrimonio',
      'lat': 6.6361,
      'lng': -73.2236,
      'imagen_url': null,
      'fuente': 'OpenStreetMap',
      'fuente_url': 'https://www.openstreetmap.org/way/123',
      'activo': true,
    });

Evento _evento() => Evento.desdeJson({
      'id': 8,
      'titulo': 'Festival de música andina',
      'descripcion': 'Encuentro de agrupaciones.',
      'municipio': 'San Gil',
      'lugar': 'Parque principal',
      'direccion': 'Carrera 6',
      'lat': 6.556,
      'lng': -73.134,
      'inicio': '2027-01-23T23:00:00.000Z',
      'fin': null,
      'aforo': 60,
      'precio': 15000,
      'imagen_url': null,
      'categoria': 'musica',
      'categoria_nombre': 'Música',
      'categoria_color': '#C83F11',
      'reservados': 42,
      'cupos_disponibles': 18,
      'distancia_km': 4.0,
    });

Future<Ruta> _rutaFalsa({
  required LatLng origen,
  required LatLng destino,
  required String etiquetaOrigen,
  required String destinoTexto,
}) async {
  return Ruta(
    origen: origen,
    destino: destino,
    puntos: [
      origen,
      LatLng((origen.latitude + destino.latitude) / 2, (origen.longitude + destino.longitude) / 2),
      destino,
    ],
    distanciaMetros: 1200,
    duracionSegundos: 240,
    etiquetaOrigen: etiquetaOrigen,
  );
}

_GeolocadorFalso _instalarGps(Position inicial) {
  final original = GeolocatorPlatform.instance;
  final falso = _GeolocadorFalso(inicial);
  GeolocatorPlatform.instance = falso;
  addTearDown(() async {
    await falso.cambios.close();
    GeolocatorPlatform.instance = original;
  });
  return falso;
}

Future<void> _asentar(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  test('PantallaComoLlegar exige un evento o un lugar turístico', () {
    expect(() => PantallaComoLlegar(), throwsAssertionError);
    expect(() => PantallaComoLlegar(evento: _evento(), lugar: _lugar()), throwsAssertionError);
  });

  testWidgets('lugar turístico: ruta desde mi ubicación, iniciar ruta y llegar', (tester) async {
    final geo = _instalarGps(_pos(6.6300, -73.2200));
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      theme: Tema.guaneGo(),
      home: PantallaComoLlegar(lugar: _lugar(), calcularRuta: _rutaFalsa),
    ));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Cómo llegar'), findsOneWidget);
    expect(find.text('Centro histórico de Barichara'), findsOneWidget);
    expect(find.text('Patrimonio · Barichara'), findsOneWidget);
    expect(
      find.text('Usa tu ubicación actual o busca una dirección para ver el recorrido hasta el lugar turístico.'),
      findsOneWidget,
    );
    expect(find.text('Iniciar ruta'), findsNothing);

    await tester.tap(find.text('Usar mi ubicación actual'));
    await _asentar(tester);

    expect(find.text('1.2 km · 4 min en carro'), findsOneWidget);
    expect(find.text('Desde: Tu ubicación actual'), findsOneWidget);
    expect(find.text('Iniciar ruta'), findsOneWidget);

    await tester.tap(find.text('Iniciar ruta'));
    await _asentar(tester);

    expect(find.text('En ruta'), findsOneWidget);
    expect(find.text('EN RUTA'), findsOneWidget);
    expect(find.text('Finalizar'), findsOneWidget);
    expect(find.text('Hasta Centro histórico de Barichara'), findsOneWidget);

    geo.cambios.add(_pos(6.6320, -73.2215));
    await _asentar(tester);
    expect(find.text('Has llegado al lugar'), findsNothing);
    expect(find.text('EN RUTA'), findsOneWidget);

    geo.cambios.add(_pos(6.6360, -73.2235));
    await _asentar(tester);

    expect(find.text('Has llegado al lugar'), findsOneWidget);
    expect(find.text('Llegaste'), findsOneWidget);
    expect(find.text('Finalizar'), findsOneWidget);

    await tester.tap(find.text('Finalizar'));
    await tester.pump();
    expect(find.text('Cómo llegar'), findsOneWidget);
    expect(find.text('Has llegado al lugar'), findsNothing);
    expect(
      find.text('Usa tu ubicación actual o busca una dirección para ver el recorrido hasta el lugar turístico.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('evento: finalizar en camino y avisar la llegada al evento', (tester) async {
    final geo = _instalarGps(_pos(6.5500, -73.1300));
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      theme: Tema.guaneGo(),
      home: PantallaComoLlegar(evento: _evento(), calcularRuta: _rutaFalsa),
    ));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Parque principal'), findsOneWidget);
    expect(find.text('Carrera 6 · San Gil'), findsOneWidget);
    expect(
      find.text('Usa tu ubicación actual o busca una dirección para ver el recorrido hasta el evento.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Usar mi ubicación actual'));
    await _asentar(tester);
    expect(find.text('Iniciar ruta'), findsOneWidget);

    await tester.tap(find.text('Iniciar ruta'));
    await _asentar(tester);
    expect(find.text('EN RUTA'), findsOneWidget);
    expect(find.text('Hasta Parque principal'), findsOneWidget);

    await tester.tap(find.text('Finalizar'));
    await tester.pump();
    expect(find.text('Cómo llegar'), findsOneWidget);
    expect(find.text('EN RUTA'), findsNothing);
    expect(find.text('Iniciar ruta'), findsOneWidget);

    await tester.tap(find.text('Iniciar ruta'));
    await _asentar(tester);
    geo.cambios.add(_pos(6.5560, -73.1339));
    await _asentar(tester);

    expect(find.text('Has llegado al evento'), findsOneWidget);
    expect(find.text('Llegaste'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('si el GPS falla un momento, la ruta sigue activa y se recupera', (tester) async {
    final geo = _instalarGps(_pos(6.6300, -73.2200));
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      theme: Tema.guaneGo(),
      home: PantallaComoLlegar(lugar: _lugar(), calcularRuta: _rutaFalsa),
    ));
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('Usar mi ubicación actual'));
    await _asentar(tester);
    await tester.tap(find.text('Iniciar ruta'));
    await _asentar(tester);
    expect(find.text('EN RUTA'), findsOneWidget);

    geo.cambios.addError(StateError('sin señal'));
    await _asentar(tester);
    expect(find.text('EN RUTA'), findsOneWidget);
    expect(find.text('La señal de ubicación está inestable. Seguimos intentando.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 50));
    geo.cambios.add(_pos(6.6360, -73.2235));
    await _asentar(tester);

    expect(find.text('Has llegado al lugar'), findsOneWidget);
    expect(find.text('Llegaste'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la ficha del lugar conserva sus datos y abre Cómo llegar', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(theme: Tema.guaneGo(), home: PantallaLugar(lugar: _lugar())));
    await tester.pump();

    expect(find.text('Datos del lugar'), findsOneWidget);
    expect(find.text('Centro histórico de Barichara'), findsOneWidget);
    final boton = find.text('Iniciar ruta');
    expect(boton, findsOneWidget);

    await tester.ensureVisible(boton);
    await tester.pump();
    await tester.tap(boton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Cómo llegar'), findsOneWidget);
    expect(find.text('Patrimonio · Barichara'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
