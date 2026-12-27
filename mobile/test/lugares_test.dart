import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vive_santander_movil/api.dart';
import 'package:vive_santander_movil/widgets/lugar_turistico.dart';
import 'package:vive_santander_movil/widgets/pin_evento.dart';

LugarTuristico _lugar({String tematica = 'patrimonio', String? imagenUrl}) => LugarTuristico.desdeJson({
      'id': 1,
      'nombre': 'Centro histórico de Barichara',
      'descripcion': 'Pueblo Patrimonio de Colombia.',
      'municipio': 'Barichara',
      'tematica': tematica,
      'lat': 6.6361,
      'lng': -73.2236,
      'imagen_url': imagenUrl,
      'fuente': 'Wikipedia',
      'fuente_url': 'https://es.wikipedia.org/wiki/Barichara',
      'activo': true,
      'distancia_km': 12.4,
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('LugarTuristico lee la respuesta de la API y tolera campos opcionales', () {
    final lugar = _lugar();
    expect(lugar.id, 1);
    expect(lugar.nombre, 'Centro histórico de Barichara');
    expect(lugar.descripcion, 'Pueblo Patrimonio de Colombia.');
    expect(lugar.municipio, 'Barichara');
    expect(lugar.tematica, 'patrimonio');
    expect(lugar.lat, 6.6361);
    expect(lugar.lng, -73.2236);
    expect(lugar.fuente, 'Wikipedia');
    expect(lugar.fuenteUrl, 'https://es.wikipedia.org/wiki/Barichara');
    expect(lugar.activo, isTrue);
    expect(lugar.distanciaKm, 12.4);

    final minimo = LugarTuristico.desdeJson({
      'id': 2,
      'nombre': 'Guane',
      'municipio': 'Barichara',
      'tematica': 'patrimonio',
      'lat': 6.678,
      'lng': -73.24,
      'fuente': 'OpenStreetMap',
      'fuente_url': 'https://www.openstreetmap.org/way/422468097',
    });
    expect(minimo.descripcion, '');
    expect(minimo.imagenUrl, isNull);
    expect(minimo.activo, isTrue);
    expect(minimo.distanciaKm, isNull);
  });

  test('cada temática tiene icono, nombre y una portada ilustrada existente', () async {
    expect(iconoTematica('naturaleza'), Icons.forest_outlined);
    expect(iconoTematica('patrimonio'), Icons.account_balance_outlined);
    expect(iconoTematica('aventura'), Icons.hiking);
    expect(iconoTematica('mirador'), Icons.photo_camera_outlined);
    expect(nombreTematica('naturaleza'), 'Naturaleza');
    expect(nombreTematica('patrimonio'), 'Patrimonio');
    expect(nombreTematica('aventura'), 'Aventura');
    expect(nombreTematica('mirador'), 'Mirador');
    expect(portadaTematica('patrimonio'), 'assets/portadas/cultural.jpg');
    expect(portadaTematica('aventura'), 'assets/portadas/deportivo.jpg');
    expect(portadaTematica('naturaleza'), 'assets/portadas/turistico.jpg');
    expect(portadaTematica('mirador'), 'assets/portadas/turistico.jpg');
    for (final tematica in ['naturaleza', 'patrimonio', 'aventura', 'mirador']) {
      final datos = await rootBundle.load(portadaTematica(tematica));
      expect(datos.lengthInBytes, greaterThan(1000));
    }
    expect(nombreTematica('desconocida'), 'Desconocida');
    expect(iconoTematica('desconocida'), Icons.forest_outlined);
  });

  testWidgets('la tarjeta de lugar muestra temática, nombre y municipio', (tester) async {
    var tocado = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          height: 196,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [TarjetaLugar(lugar: _lugar(), alTocar: () => tocado++)],
          ),
        ),
      ),
    ));
    await tester.pump();
    expect(find.text('PATRIMONIO'), findsOneWidget);
    expect(find.text('Centro histórico de Barichara'), findsOneWidget);
    expect(find.text('Barichara'), findsOneWidget);
    await tester.tap(find.byType(TarjetaLugar));
    expect(tocado, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el pin de lugar conserva el color personalizado y el icono de la temática', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Row(
          children: [
            PinEvento(icono: Icons.forest_outlined, color: Colors.green),
            PinEvento(seleccionado: true, icono: Icons.hiking, color: Colors.green),
          ],
        ),
      ),
    ));
    final iconos = tester.widgetList<Icon>(find.byIcon(Icons.location_on)).toList();
    expect(iconos.length, 2);
    expect(iconos.every((i) => i.color == Colors.green), isTrue);
    expect(find.byIcon(Icons.forest_outlined), findsOneWidget);
    expect(find.byIcon(Icons.hiking), findsOneWidget);
  });
}
