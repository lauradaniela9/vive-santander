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

  test('fechaLarga usa días y meses en español', () {
    final fecha = DateTime(2026, 12, 12, 17, 0);
    expect(fechaLarga(fecha), 'Sábado, 12 de diciembre · 5:00 p. m.');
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

    expect(find.text('Cuenta de demostración'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Visitante'), findsOneWidget);
    expect(find.text('Organizador'), findsNothing);
    expect(
      find.text(
        'Esta aplicación es para visitantes. Si organizas eventos, gestiona tu agenda en la versión web de Vive Santander.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('el registro pide privacidad y mayoría de edad', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PantallaEntrar()));
    await tester.tap(find.text('Crear cuenta'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Acepto el aviso de privacidad'), findsOneWidget);
    expect(find.text('Confirmo que soy mayor de 18 años.'), findsOneWidget);
    expect(find.text('Crear mi cuenta'), findsOneWidget);
  });
}
