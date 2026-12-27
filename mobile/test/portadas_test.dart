import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vive_santander_movil/api.dart';
import 'package:vive_santander_movil/widgets/pin_evento.dart';
import 'package:vive_santander_movil/widgets/portada_evento.dart';

Evento _evento({String? imagenUrl}) => Evento.desdeJson({
      'id': 1,
      'titulo': 'Evento de prueba',
      'descripcion': 'Descripción',
      'municipio': 'San Gil',
      'lugar': 'Parque principal',
      'direccion': 'Carrera 6',
      'lat': 6.556,
      'lng': -73.134,
      'inicio': '2027-01-23T23:00:00.000Z',
      'fin': null,
      'aforo': 60,
      'precio': 0,
      'imagen_url': imagenUrl,
      'categoria': 'gastronomico',
      'categoria_nombre': 'Gastronómico',
      'categoria_color': '#D97706',
      'reservados': 0,
      'cupos_disponibles': 60,
      'distancia_km': null,
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('cada categoría tiene su portada ilustrada y su icono', () async {
    expect(portadaCategoria('cultural'), 'assets/portadas/cultural.jpg');
    expect(portadaCategoria('musical'), 'assets/portadas/musical.jpg');
    expect(portadaCategoria('gastronomico'), 'assets/portadas/gastronomico.jpg');
    expect(portadaCategoria('deportivo'), 'assets/portadas/deportivo.jpg');
    expect(portadaCategoria('turistico'), 'assets/portadas/turistico.jpg');
    expect(portadaCategoria('artesanal'), 'assets/portadas/artesanal.jpg');
    expect(portadaCategoria('desconocida'), 'assets/portadas/cultural.jpg');
    expect(iconoCategoria('musical'), Icons.music_note);
    expect(iconoCategoria('gastronomico'), Icons.restaurant);
    expect(iconoCategoria('deportivo'), Icons.directions_run);
    expect(iconoCategoria('turistico'), Icons.landscape_outlined);
    expect(iconoCategoria('artesanal'), Icons.palette_outlined);
    expect(iconoCategoria('cultural'), Icons.theater_comedy_outlined);

    final datos = await rootBundle.load(portadaCategoria('musical'));
    expect(datos.lengthInBytes, greaterThan(1000));
  });

  testWidgets('la portada muestra la ilustración de la categoría cuando no hay imagen', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 80,
            height: 80,
            child: PortadaEvento(evento: _evento(), borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
    ));
    await tester.pump();
    expect(find.byType(Image), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el pin muestra el icono de la categoría sin perder el color del marcador', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Row(
          children: [
            PinEvento(icono: Icons.music_note),
            PinEvento(seleccionado: true, icono: Icons.restaurant),
          ],
        ),
      ),
    ));
    expect(find.byIcon(Icons.location_on), findsNWidgets(2));
    expect(find.byIcon(Icons.music_note), findsOneWidget);
    expect(find.byIcon(Icons.restaurant), findsOneWidget);
  });
}
