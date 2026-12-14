import 'package:flutter/material.dart';

import 'pantallas/cuenta.dart';
import 'pantallas/explorar.dart';
import 'pantallas/para_ti.dart';
import 'pantallas/reservas.dart';
import 'sesion.dart';
import 'util.dart';

void main() {
  runApp(const AplicacionViveSantander());
}

class AplicacionViveSantander extends StatefulWidget {
  const AplicacionViveSantander({super.key});

  @override
  State<AplicacionViveSantander> createState() => _AplicacionViveSantanderState();
}

class _AplicacionViveSantanderState extends State<AplicacionViveSantander> {
  @override
  void initState() {
    super.initState();
    Sesion.instancia.iniciar();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vive Santander',
      debugShowCheckedModeBanner: false,
      theme: Tema.viveSantander(),
      home: AnimatedBuilder(
        animation: Sesion.instancia,
        builder: (context, _) {
          if (Sesion.instancia.cargando) {
            return const Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.travel_explore, size: 56, color: azul),
                    SizedBox(height: 14),
                    Text('Vive Santander', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: azul)),
                    SizedBox(height: 16),
                    CircularProgressIndicator(),
                  ],
                ),
              ),
            );
          }
          return const _Marco();
        },
      ),
    );
  }
}

class Tema {
  static ThemeData viveSantander() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: azul).copyWith(
        primary: azul,
        secondary: acento,
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: const Color(0xFFF8F6F1),
    );
    final texto = base.textTheme.apply(bodyColor: const Color(0xFF22303C), displayColor: azul);
    return base.copyWith(
      textTheme: texto,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: azul,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: azul),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFE7E2D8)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFD5D0C5))),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFD5D0C5))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: azul, width: 1.6)),
        isDense: true,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: azul,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: azul,
          side: const BorderSide(color: Color(0xFFC9C2B4)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: Colors.white,
        selectedColor: azul,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        secondaryLabelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
        side: const BorderSide(color: Color(0xFFD5D0C5)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        checkmarkColor: Colors.white,
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}

class _Marco extends StatefulWidget {
  const _Marco();

  @override
  State<_Marco> createState() => _MarcoState();
}

class _MarcoState extends State<_Marco> {
  int _indice = 0;

  static const _pantallas = [
    PantallaExplorar(),
    PantallaParaTi(),
    PantallaReservas(),
    PantallaCuenta(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _indice, children: _pantallas),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indice,
        onDestinationSelected: (i) => setState(() => _indice = i),
        backgroundColor: Colors.white,
        indicatorColor: arena,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: 'Explorar'),
          NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome), label: 'Para ti'),
          NavigationDestination(
              icon: Icon(Icons.confirmation_number_outlined),
              selectedIcon: Icon(Icons.confirmation_number),
              label: 'Reservas'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Cuenta'),
        ],
      ),
    );
  }
}
