import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vive_santander_movil/api.dart';
import 'package:vive_santander_movil/pantallas/entrar.dart';
import 'package:vive_santander_movil/util.dart';

void main() {
  test('precioCOP muestra Gratis y separa miles', () {
    expect(precioCOP(0), 'Gratis');
    expect(precioCOP(15000), r'$ 15.000');
    expect(precioCOP(35000.4), r'$ 35.000');
  });

  test('fechaLarga usa d\u00edas y meses en espa\u00f1ol', () {
    final fecha = DateTime(2026, 12, 12, 17, 0);
    expect(fechaLarga(fecha), 'S\u00e1bado, 12 de diciembre \u00b7 5:00 p. m.');
    expect(fechaCorta(fecha), '12 DIC');
  });

  test('Evento.desdeJson interpreta la respuesta de la API', () {
    final evento = Evento.desdeJson({
      'id': 3,
      'titulo': 'Noche de Museos',
      'descripcion': 'Recorrido nocturno.',
      'municipio': 'Bucaramanga',
      'lugar': 'Casa de la Cultura',
      'direccion': 'Carrera 12 # 11-54',
      'lat': 7.1193,
      'lng': -73.1227,
      'inicio': '2026-12-12T17:00:00.000Z',
      'fin': null,
      'aforo': 150,
      'precio': 15000,
      'imagen_url': null,
      'categoria': 'cultural',
      'categoria_nombre': 'Cultural',
      'categoria_color': '#7C3AED',
      'reservados': 1,
      'cupos_disponibles': 149,
      'distancia_km': 2.4,
      'score': 92.5,
      'motivos': ['Coincide con tus intereses'],
    });

    expect(evento.titulo, 'Noche de Museos');
    expect(evento.precio, 15000);
    expect(evento.cuposDisponibles, 149);
    expect(evento.distanciaKm, 2.4);
    expect(evento.score, 92.5);
    expect(evento.fin, isNull);
  });

  testWidgets('la entrada de la app es solo para visitantes', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PantallaEntrar()));

    expect(find.text('Entrar como visitante (demo)'), findsOneWidget);
    expect(find.text('Organizador'), findsNothing);
    expect(
      find.text(
        'Esta aplicaci\u00f3n es para visitantes. Si organizas eventos, gestiona tu agenda en la versi\u00f3n web de Vive Santander.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('el registro pide privacidad y mayor\u00eda de edad', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: PantallaEntrar()));

    expect(find.text('Bienvenido de nuevo'), findsOneWidget);
    expect(find.text('Inicia sesi\u00f3n para descubrir Santander.'), findsOneWidget);
    expect(find.text('Recordarme'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('entrar-cambiar-modo')));
    await tester.tap(find.byKey(const ValueKey('entrar-cambiar-modo')));
    await tester.pumpAndSettle();

    expect(find.text('Crea tu cuenta'), findsWidgets);
    expect(find.textContaining('Acepto los t\u00e9rminos y condiciones'), findsOneWidget);
    expect(find.text('Confirmo que soy mayor de 18 a\u00f1os.'), findsOneWidget);
    expect(find.text('Crear mi cuenta'), findsOneWidget);
  });
}
