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
    final ancho = MediaQuery.sizeOf(context).width;
    final alto = MediaQuery.sizeOf(context).height;
    // La imagen trae el dise?o completo; los botones van en el espacio inferior.
    // Subidos para que "Explorar como invitado" no quede sobre el paisaje.
    final bottomPad = (alto * 0.18).clamp(120.0, 190.0);
    final horizontalPad = (ancho * 0.08).clamp(24.0, 40.0);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Dise?o completo de fondo, pegado a los bordes.
          Image.asset(
            'assets/marca/diseno_inicio.png',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            errorBuilder: (context, error, stackTrace) => Container(
              color: crema,
              alignment: Alignment.center,
              child: const Icon(Icons.image_not_supported_outlined, size: 64, color: teal),
            ),
          ),
          // Botones sobre el espacio previsto en la imagen.
          SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(horizontalPad, 16, horizontalPad, bottomPad),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    key: const ValueKey('bienvenida-iniciar-sesion'),
                    onPressed: () => _abrirAcceso(context),
                    icon: const Icon(Icons.person_outline_rounded),
                    label: const Text('INICIAR SESI\u00d3N'),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    key: const ValueKey('bienvenida-registrarse'),
                    onPressed: () => _abrirAcceso(context, registro: true),
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: const Text('REGISTRARSE'),
                  ),
                  const SizedBox(height: 16),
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
          ),
        ],
      ),
    );
  }
}
