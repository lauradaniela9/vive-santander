import 'package:flutter/material.dart';

import '../util.dart';
import 'entrar.dart';

class PantallaBienvenida extends StatelessWidget {
  const PantallaBienvenida({super.key, required this.onExplorarSinCuenta});

  final VoidCallback onExplorarSinCuenta;

  static const _fondo = Color(0xFFFDF0D8);
  static const _naranja = Color(0xFFF36C16);
  static const _verde = Color(0xFF085C42);
  static const _cremaBoton = Color(0xFFFFFCF4);

  Future<void> _abrirAcceso(BuildContext context, {bool registro = false}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PantallaEntrar(inicioRegistro: registro)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fondo,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            const imageAspect = 1080 / 2193;
            final maxW = constraints.maxWidth;
            final maxH = constraints.maxHeight;

            double imgW = maxW;
            double imgH = imgW / imageAspect;
            if (imgH > maxH) {
              imgH = maxH;
              imgW = imgH * imageAspect;
            }
            final left = (maxW - imgW) / 2;
            final top = (maxH - imgH) / 2;

            final btnW = imgW * 0.87;
            final btnLeft = left + (imgW - btnW) / 2;
            const btnH = 48.0;

            return Stack(
              children: [
                Positioned(
                  left: left,
                  top: top,
                  width: imgW,
                  height: imgH,
                  child: Image.asset(
                    'assets/marca/diseno_inicio_sin_botones.png',
                    fit: BoxFit.contain,
                    alignment: Alignment.center,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: _fondo,
                      alignment: Alignment.center,
                      child: const Icon(Icons.image_not_supported_outlined, size: 64, color: _verde),
                    ),
                  ),
                ),
                // 1. INICIAR SESI?N
                Positioned(
                  left: btnLeft,
                  top: top + imgH * 0.643,
                  width: btnW,
                  height: btnH,
                  child: FilledButton(
                    key: const ValueKey('bienvenida-iniciar-sesion'),
                    onPressed: () => _abrirAcceso(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: _naranja,
                      foregroundColor: Colors.white,
                      minimumSize: Size(btnW, btnH),
                      padding: EdgeInsets.zero,
                      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      shape: const StadiumBorder(),
                      elevation: 0,
                    ),
                    child: const Text('INICIAR SESI\u00d3N'),
                  ),
                ),
                // 2. REGISTRARSE
                Positioned(
                  left: btnLeft,
                  top: top + imgH * 0.718,
                  width: btnW,
                  height: btnH,
                  child: OutlinedButton(
                    key: const ValueKey('bienvenida-registrarse'),
                    onPressed: () => _abrirAcceso(context, registro: true),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: _cremaBoton,
                      foregroundColor: _verde,
                      minimumSize: Size(btnW, btnH),
                      padding: EdgeInsets.zero,
                      side: const BorderSide(color: _verde, width: 2),
                      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text('REGISTRARSE'),
                  ),
                ),
                // 3. Explorar como invitado (centro al 80.9% del alto de la imagen)
                Positioned(
                  left: btnLeft,
                  top: top + imgH * 0.809 - (btnH / 2),
                  width: btnW,
                  height: btnH,
                  child: TextButton(
                    key: const ValueKey('bienvenida-sin-cuenta'),
                    onPressed: onExplorarSinCuenta,
                    style: TextButton.styleFrom(
                      foregroundColor: _verde,
                      minimumSize: Size(btnW, btnH),
                      padding: EdgeInsets.zero,
                      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text('Explorar como invitado'),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
