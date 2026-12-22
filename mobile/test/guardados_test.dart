import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vive_santander_movil/api.dart';
import 'package:vive_santander_movil/pantallas/guardados.dart';
import 'package:vive_santander_movil/widgets/evento_tarjeta.dart';

Evento _evento() => Evento.desdeJson({
      'id': 3,
      'titulo': 'Noche de Museos',
      'descripcion': 'Recorrido nocturno.',
      'municipio': 'Bucaramanga',
      'lugar': 'Casa de la Cultura',
      'direccion': 'Carrera 12 # 11-54',
      'lat': 7.1193,
      'lng': -73.1227,
      'inicio': '2026-12-20T17:00:00.000Z',
      'fin': null,
      'aforo': 150,
      'precio': 15000,
      'imagen_url': null,
      'categoria': 'cultural',
      'categoria_nombre': 'Cultural',
      'categoria_color': '#7C3AED',
      'reservados': 1,
      'cupos_disponibles': 149,
      'distancia_km': null,
    });

void main() {
  testWidgets('Guardados invita a ingresar si no hay sesión', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PantallaGuardados()));

    expect(find.text('Guardados'), findsOneWidget);
    expect(find.text('Volver'), findsOneWidget);
    expect(find.text('Ingresa para ver tus guardados'), findsOneWidget);
    expect(find.text('Ingresar'), findsOneWidget);
  });

  testWidgets('la tarjeta muestra el corazón y pide sesión al tocarlo', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: EventoTarjeta(evento: _evento(), alTocar: () {}),
      ),
    ));

    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsNothing);

    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pumpAndSettle();

    expect(find.text('Cuenta de demostración'), findsOneWidget);
  });
}
