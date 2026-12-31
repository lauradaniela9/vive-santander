import 'package:flutter/material.dart';

import '../util.dart';
import 'entrar.dart';

class PantallaBienvenida extends StatelessWidget {
  const PantallaBienvenida({super.key, required this.onExplorarSinCuenta});

  final VoidCallback onExplorarSinCuenta;

  Future<void> _abrirAcceso(BuildContext context, {bool registro = false}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PantallaEntrar(inicioRegistro: registro)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final alto = MediaQuery.sizeOf(context).height;
    final altoHero = (alto * 0.58).clamp(360.0, 560.0);
    final altoChicamocha = (alto * 0.16).clamp(110.0, 170.0);
    return Scaffold(
      backgroundColor: crema,
      body: Stack(
        children: [
          // Foto inferior (reemplaza las ondas). Va al fondo, sin texto encima.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Image.asset(
              'assets/marca/chicamocha.png',
              width: double.infinity,
              height: altoChicamocha,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Imagen de inicio (incluye foto + logo) pegada a los bordes.
                        Image.asset(
                          'assets/marca/pantalla_inicio.png',
                          width: double.infinity,
                          height: altoHero,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          errorBuilder: (context, error, stackTrace) => Container(
                            width: double.infinity,
                            height: altoHero,
                            color: const Color(0xFFFFE8C5),
                            alignment: Alignment.center,
                            child: const Icon(Icons.landscape_rounded, size: 90, color: teal),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(24, 18, 24, altoChicamocha + 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              FilledButton.icon(
                                key: const ValueKey('bienvenida-iniciar-sesion'),
                                onPressed: () => _abrirAcceso(context),
                                icon: const Icon(Icons.person_outline_rounded),
                                label: const Text('INICIAR SESI\u00d3N'),
                              ),
                              const SizedBox(height: 13),
                              OutlinedButton.icon(
                                key: const ValueKey('bienvenida-registrarse'),
                                onPressed: () => _abrirAcceso(context, registro: true),
                                icon: const Icon(Icons.person_add_alt_1_rounded),
                                label: const Text('REGISTRARSE'),
                              ),
                              const SizedBox(height: 18),
                              Center(
                                child: TextButton(
                                  key: const ValueKey('bienvenida-sin-cuenta'),
                                  onPressed: onExplorarSinCuenta,
                                  style: TextButton.styleFrom(
                                    foregroundColor: teal,
                                    textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                                  ),
                                  child: const FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.visibility_outlined, size: 20),
                                        SizedBox(width: 8),
                                        Text('EXPLORAR COMO INVITADO'),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
