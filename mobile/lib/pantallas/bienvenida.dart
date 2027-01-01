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
    // La imagen trae el dise?o completo; no se modifica.
    // Botones compactos en el espacio inferior para no tapar el texto/paisaje de la imagen.
    final bottomPad = (alto * 0.10).clamp(56.0, 96.0);
    final horizontalPad = (ancho * 0.10).clamp(28.0, 44.0);

    final botonPrincipal = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(46),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
    final botonSecundario = OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(46),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      side: const BorderSide(color: teal, width: 1.4),
      backgroundColor: Colors.white.withValues(alpha: .78),
    );

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Dise?o completo de fondo, pegado a los bordes (sin cambios).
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
                    style: botonPrincipal,
                    icon: const Icon(Icons.person_outline_rounded, size: 20),
                    label: const Text('INICIAR SESI\u00d3N'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    key: const ValueKey('bienvenida-registrarse'),
                    onPressed: () => _abrirAcceso(context, registro: true),
                    style: botonSecundario,
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
                    label: const Text('REGISTRARSE'),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: TextButton(
                      key: const ValueKey('bienvenida-sin-cuenta'),
                      onPressed: onExplorarSinCuenta,
                      style: TextButton.styleFrom(
                        foregroundColor: teal,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                      ),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.visibility_outlined, size: 18),
                            SizedBox(width: 6),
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
