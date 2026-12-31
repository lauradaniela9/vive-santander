import 'package:flutter/material.dart';

import 'navegacion.dart';
import 'pantallas/bienvenida.dart';
import 'pantallas/cuenta.dart';
import 'pantallas/explorar.dart';
import 'pantallas/mapa.dart';
import 'pantallas/para_ti.dart';
import 'pantallas/reservas.dart';
import 'sesion.dart';
import 'util.dart';

void main() {
  runApp(const AplicacionGuaneGo());
}

class AplicacionGuaneGo extends StatefulWidget {
  const AplicacionGuaneGo({super.key});

  @override
  State<AplicacionGuaneGo> createState() => _AplicacionGuaneGoState();
}

class _AplicacionGuaneGoState extends State<AplicacionGuaneGo> {
  bool _invitado = false;
  bool _estabaAutenticado = false;

  @override
  void initState() {
    super.initState();
    Sesion.instancia.addListener(_alCambiarSesion);
    Sesion.instancia.iniciar();
  }

  @override
  void dispose() {
    Sesion.instancia.removeListener(_alCambiarSesion);
    super.dispose();
  }

  void _alCambiarSesion() {
    final autenticado = Sesion.instancia.autenticado;
    if (_estabaAutenticado && !autenticado) {
      indiceTab.value = tabExplorar;
      if (_invitado) setState(() => _invitado = false);
    }
    _estabaAutenticado = autenticado;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vive Santander',
      debugShowCheckedModeBanner: false,
      theme: Tema.guaneGo(),
      home: AnimatedBuilder(
        animation: Sesion.instancia,
        builder: (context, _) {
          if (Sesion.instancia.cargando) {
            return const _PantallaCarga();
          }
          if (!Sesion.instancia.autenticado && !_invitado) {
            return PantallaBienvenida(onExplorarSinCuenta: () => setState(() => _invitado = true));
          }
          return const _Marco();
        },
      ),
    );
  }
}

class Tema {
  static ThemeData guaneGo() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: teal).copyWith(
        primary: teal,
        secondary: terracota,
        tertiary: terracota,
        surface: Colors.white,
        onSurface: textoOscuro,
      ),
      scaffoldBackgroundColor: crema,
    );
    final texto = base.textTheme.apply(bodyColor: textoOscuro, displayColor: textoOscuro);
    return base.copyWith(
      textTheme: texto,
      appBarTheme: const AppBarTheme(
        backgroundColor: crema,
        surfaceTintColor: Colors.transparent,
        foregroundColor: teal,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textoOscuro),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: bordeCalido),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        hintStyle: const TextStyle(color: grisSuave, fontWeight: FontWeight.w400),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: bordeCalido)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: bordeCalido)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: teal, width: 1.5)),
        isDense: true,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: terracota,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(54),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: teal,
          backgroundColor: Colors.white.withValues(alpha: .78),
          side: const BorderSide(color: teal, width: 1.4),
          minimumSize: const Size.fromHeight(54),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: Colors.white,
        selectedColor: teal,
        showCheckmark: false,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textoOscuro),
        secondaryLabelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
        side: const BorderSide(color: bordeCalido),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 70,
        indicatorColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith((estados) => IconThemeData(
              size: 24,
              color: estados.contains(WidgetState.selected) ? terracota : grisSuave,
            )),
        labelTextStyle: WidgetStateProperty.resolveWith((estados) => TextStyle(
              fontSize: 11.5,
              fontWeight: estados.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
              color: estados.contains(WidgetState.selected) ? terracota : grisSuave,
            )),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: teal),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: crema, surfaceTintColor: Colors.transparent),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: teal,
        selectionColor: durazno,
        selectionHandleColor: teal,
      ),
    );
  }
}

class _PantallaCarga extends StatelessWidget {
  const _PantallaCarga();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: crema,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.location_on_rounded, size: 90, color: terracota),
            SizedBox(height: 16),
            CircularProgressIndicator(color: teal),
          ],
        ),
      ),
    );
  }
}

class _Marco extends StatefulWidget {
  const _Marco();

  @override
  State<_Marco> createState() => _MarcoState();
}

class _MarcoState extends State<_Marco> {
  static const _pantallas = [
    PantallaExplorar(),
    PantallaMapa(),
    PantallaParaTi(),
    PantallaReservas(),
    PantallaCuenta(),
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: indiceTab,
      builder: (context, indice, _) {
        return Scaffold(
          body: IndexedStack(index: indice, children: _pantallas),
          bottomNavigationBar: DecoratedBox(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: bordeCalido)),
            ),
            child: NavigationBar(
              selectedIndex: indice,
              onDestinationSelected: (i) => indiceTab.value = i,
              destinations: const [
                NavigationDestination(
                    icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: 'Explorar'),
                NavigationDestination(
                    icon: Icon(Icons.location_on_outlined), selectedIcon: Icon(Icons.location_on), label: 'Mapa'),
                NavigationDestination(
                    icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome), label: 'Para ti'),
                NavigationDestination(
                    icon: Icon(Icons.confirmation_number_outlined),
                    selectedIcon: Icon(Icons.confirmation_number),
                    label: 'Reservas'),
                NavigationDestination(
                    icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Cuenta'),
              ],
            ),
          ),
        );
      },
    );
  }
}
