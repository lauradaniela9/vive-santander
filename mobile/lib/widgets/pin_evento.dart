import 'package:flutter/material.dart';

import '../util.dart';

class PinEvento extends StatelessWidget {
  const PinEvento({super.key, this.seleccionado = false, this.icono = Icons.event_outlined, this.color});

  final bool seleccionado;
  final IconData icono;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tamano = seleccionado ? 46.0 : 40.0;
    final tono = color ?? (seleccionado ? teal : terracota);
    return SizedBox(
      width: tamano,
      height: tamano,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Icon(
            Icons.location_on,
            size: tamano,
            color: tono,
            shadows: const [Shadow(color: Color(0x40000000), blurRadius: 5, offset: Offset(0, 2))],
          ),
          Positioned(
            top: tamano * 0.2,
            child: Container(
              width: tamano * 0.4,
              height: tamano * 0.4,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: Icon(icono, size: tamano * 0.27, color: tono),
            ),
          ),
        ],
      ),
    );
  }
}
