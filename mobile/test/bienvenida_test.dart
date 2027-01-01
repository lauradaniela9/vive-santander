import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vive_santander_movil/main.dart';
import 'package:vive_santander_movil/pantallas/bienvenida.dart';
import 'package:vive_santander_movil/util.dart';

void main() {
  testWidgets('la bienvenida ofrece iniciar sesion, registrarse y explorar como invitado', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var invitado = false;

    await tester.pumpWidget(MaterialApp(
      theme: Tema.guaneGo(),
      home: PantallaBienvenida(onExplorarSinCuenta: () => invitado = true),
    ));

    expect(find.byKey(const ValueKey('bienvenida-iniciar-sesion')), findsOneWidget);
    expect(find.text('REGISTRARSE'), findsOneWidget);
    expect(find.text('Explorar como invitado'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Explorar como invitado'));
    expect(invitado, isTrue);

    await tester.tap(find.text('REGISTRARSE'));
    await tester.pumpAndSettle();
    expect(find.text('Crea tu cuenta'), findsOneWidget);
    expect(find.text('Crear mi cuenta'), findsOneWidget);

    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bienvenida-iniciar-sesion')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('bienvenida-iniciar-sesion')));
    await tester.pumpAndSettle();
    expect(find.text('Bienvenido de nuevo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sin sesion la aplicacion arranca en la bienvenida', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const AplicacionGuaneGo());
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byKey(const ValueKey('bienvenida-iniciar-sesion')), findsOneWidget);
    expect(find.text('Explorar como invitado'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });
}
