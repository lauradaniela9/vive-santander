import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vive_santander_movil/api.dart';
import 'package:vive_santander_movil/main.dart';
import 'package:vive_santander_movil/pantallas/como_llegar.dart';
import 'package:vive_santander_movil/pantallas/cuenta.dart';
import 'package:vive_santander_movil/pantallas/para_ti.dart';
import 'package:vive_santander_movil/pantallas/reservas.dart';
import 'package:vive_santander_movil/util.dart';
import 'package:vive_santander_movil/widgets/evento_tarjeta.dart';
import 'package:vive_santander_movil/widgets/pin_evento.dart';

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

void main() {
  test('fechaCortaHora usa día corto, mes corto y hora de 12 horas', () {
    expect(fechaCortaHora(DateTime(2027, 1, 23, 18)), 'Sáb 23 ene · 6:00 p. m.');
    expect(fechaCortaHora(DateTime(2026, 12, 22, 10)), 'Mar 22 dic · 10:00 a. m.');
  });

  testWidgets('la tarjeta rediseñada conserva toda la información del evento', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      theme: Tema.guaneGo(),
      home: Scaffold(
        body: ListView(children: [EventoTarjeta(evento: _evento(), alTocar: () {})]),
      ),
    ));

    expect(find.text('Festival de música andina'), findsOneWidget);
    expect(find.text(fechaLarga(DateTime(2027, 1, 23, 18).toLocal())), findsOneWidget);
    expect(find.text('Parque principal · San Gil'), findsOneWidget);
    expect(find.text('18 cupos disponibles'), findsOneWidget);
    expect(find.text(r'$ 15.000'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la pantalla Para ti muestra cabecera, intereses y ubicación', (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      theme: Tema.guaneGo(),
      home: const PantallaParaTi(),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Para ti'), findsOneWidget);
    expect(find.text('HECHO PARA TI'), findsOneWidget);
    expect(find.text('Tu próxima experiencia en Santander'), findsOneWidget);
    expect(find.text('Tus intereses'), findsOneWidget);
    expect(find.text('Usar mi ubicación'), findsOneWidget);
    expect(find.text('Recomendados para ti'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la pantalla Reservas invita a ingresar sin sesión', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      theme: Tema.guaneGo(),
      home: const PantallaReservas(),
    ));

    expect(find.text('Mis reservas'), findsOneWidget);
    expect(find.text('Ingresa para ver tus reservas'), findsOneWidget);
    expect(find.text('Guarda tus códigos y administra tus cupos desde el teléfono.'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Ingresar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la pantalla Cuenta invita a ingresar sin sesión', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      theme: Tema.guaneGo(),
      home: const PantallaCuenta(),
    ));

    expect(find.text('Mi cuenta'), findsOneWidget);
    expect(find.text('Tu cuenta en GuaneGo'), findsOneWidget);
    expect(find.textContaining('Crea una cuenta para reservar cupos'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Ingresar o crear cuenta'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la pantalla Cómo llegar muestra cabecera, evento, buscador y ayuda', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      theme: Tema.guaneGo(),
      home: PantallaComoLlegar(evento: _evento()),
    ));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Cómo llegar'), findsOneWidget);
    expect(find.text('Volver'), findsOneWidget);
    expect(find.text('Parque principal'), findsOneWidget);
    expect(find.text('Carrera 6 · San Gil'), findsOneWidget);
    expect(find.text('Escribe una dirección, barrio o lugar'), findsOneWidget);
    expect(find.text('Usar mi ubicación actual'), findsOneWidget);
    expect(
      find.text('Usa tu ubicación actual o busca una dirección para ver el recorrido hasta el evento.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('el pin del mapa cambia de color cuando está seleccionado', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Row(
          children: [
            PinEvento(),
            PinEvento(seleccionado: true),
          ],
        ),
      ),
    ));

    final pines = tester.widgetList<Icon>(find.byIcon(Icons.location_on)).toList();
    expect(pines, hasLength(2));
    expect(pines[0].color, terracota);
    expect(pines[1].color, teal);
  });
}
