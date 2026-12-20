import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vive_santander_movil/widgets/filtros_explorar.dart';

class _Resultado {
  FiltrosExplorar? valor;
}

Future<_Resultado> _abrir(
  WidgetTester tester, {
  required FiltrosExplorar actuales,
  required bool hayUbicacion,
}) async {
  final holder = _Resultado();
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            holder.valor = await abrirHojaFiltros(
              context,
              actuales: actuales,
              municipios: const [MapEntry('Bucaramanga', 4), MapEntry('Barichara', 2)],
              hayUbicacion: hayUbicacion,
            );
          },
          child: const Text('Abrir filtros'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('Abrir filtros'));
  await tester.pumpAndSettle();
  return holder;
}

void main() {
  testWidgets('sin ubicación permite ordenar por precio y filtrar por municipio', (tester) async {
    final holder = await _abrir(tester, actuales: const FiltrosExplorar(), hayUbicacion: false);

    expect(find.text('Ordenar por'), findsOneWidget);
    expect(find.text('Radio de cercanía'), findsNothing);
    expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Más cercanos')).onSelected, isNull);
    expect(find.text('Bucaramanga (4)'), findsOneWidget);

    await tester.tap(find.text('Menor precio'));
    await tester.pump();
    await tester.tap(find.text('Barichara (2)'));
    await tester.pump();
    await tester.tap(find.text('Aplicar filtros'));
    await tester.pumpAndSettle();

    expect(holder.valor?.orden, 'precio');
    expect(holder.valor?.municipio, 'Barichara');
    expect(holder.valor?.radioKm, isNull);
  });

  testWidgets('con ubicación activa permite ordenar por distancia y elegir el radio', (tester) async {
    final holder = await _abrir(
      tester,
      actuales: const FiltrosExplorar(orden: 'distancia', radioKm: 10),
      hayUbicacion: true,
    );

    expect(find.text('Radio de cercanía'), findsOneWidget);
    await tester.tap(find.text('20 km'));
    await tester.pump();
    await tester.tap(find.text('Aplicar filtros'));
    await tester.pumpAndSettle();

    expect(holder.valor?.orden, 'distancia');
    expect(holder.valor?.radioKm, 20);
    expect(holder.valor?.hayCambios, isTrue);
  });

  testWidgets('Limpiar restablece orden, municipio y radio', (tester) async {
    final holder = await _abrir(
      tester,
      actuales: const FiltrosExplorar(orden: 'precio', municipio: 'Bucaramanga', radioKm: 5),
      hayUbicacion: true,
    );

    await tester.tap(find.text('Limpiar'));
    await tester.pump();
    await tester.tap(find.text('Aplicar filtros'));
    await tester.pumpAndSettle();

    expect(holder.valor?.hayCambios, isFalse);
    expect(holder.valor?.orden, 'fecha');
    expect(holder.valor?.municipio, isNull);
    expect(holder.valor?.radioKm, isNull);
  });
}
