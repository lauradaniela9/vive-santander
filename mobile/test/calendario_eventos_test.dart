import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vive_santander_movil/api.dart';
import 'package:vive_santander_movil/util.dart';
import 'package:vive_santander_movil/widgets/calendario_eventos.dart';

Evento _evento(int id, String titulo, DateTime inicio) => Evento.desdeJson({
      'id': id,
      'titulo': titulo,
      'descripcion': '',
      'municipio': 'Bucaramanga',
      'lugar': 'Parque Principal',
      'direccion': '',
      'lat': 7.1193,
      'lng': -73.1227,
      'inicio': inicio.toIso8601String(),
      'fin': null,
      'aforo': 100,
      'precio': 0,
      'imagen_url': null,
      'categoria': 'musical',
      'categoria_nombre': 'Musical',
      'categoria_color': '#DB2777',
      'reservados': 0,
      'cupos_disponibles': 100,
    });

List<Evento> _eventos() => [
      _evento(1, 'Concierto de Prueba', DateTime(2026, 12, 20, 18)),
      _evento(2, 'Teatro Nocturno', DateTime(2026, 12, 20, 20)),
      _evento(3, 'Cabalgata de Reyes', DateTime(2027, 1, 5, 10)),
    ];

Future<void> _montar(WidgetTester tester, {ValueChanged<Evento>? alTocar}) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(body: CalendarioEventos(eventos: _eventos(), alTocar: alTocar ?? (_) {})),
  ));
}

void main() {
  testWidgets('abre en el mes del primer evento y muestra su agenda', (tester) async {
    await _montar(tester);

    expect(find.text('Diciembre 2026'), findsOneWidget);
    expect(find.text(fechaDia(DateTime(2026, 12, 20))), findsOneWidget);
    expect(find.text('Concierto de Prueba'), findsOneWidget);
    expect(find.text('Teatro Nocturno'), findsOneWidget);
    expect(find.text('Cabalgata de Reyes'), findsNothing);
  });

  testWidgets('al tocar un día sin eventos lo indica', (tester) async {
    await _montar(tester);

    await tester.tap(find.byKey(const ValueKey('calendario-dia-15')));
    await tester.pump();

    expect(find.text(fechaDia(DateTime(2026, 12, 15))), findsOneWidget);
    expect(find.text('No hay eventos este día.'), findsOneWidget);
  });

  testWidgets('navega entre meses y muestra los eventos del mes', (tester) async {
    await _montar(tester);

    await tester.tap(find.byTooltip('Mes siguiente'));
    await tester.pump();
    expect(find.text('Enero 2027'), findsOneWidget);
    expect(find.text('Cabalgata de Reyes'), findsOneWidget);
    expect(find.text(fechaDia(DateTime(2027, 1, 5))), findsOneWidget);

    await tester.tap(find.byTooltip('Mes anterior'));
    await tester.pump();
    expect(find.text('Diciembre 2026'), findsOneWidget);
    expect(find.text('Concierto de Prueba'), findsOneWidget);
  });

  testWidgets('tocar una tarjeta devuelve el evento seleccionado', (tester) async {
    final elegidos = <int>[];
    await _montar(tester, alTocar: (e) => elegidos.add(e.id));

    await tester.ensureVisible(find.text('Concierto de Prueba'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Concierto de Prueba'));
    await tester.pump();

    expect(elegidos, [1]);
  });
}
