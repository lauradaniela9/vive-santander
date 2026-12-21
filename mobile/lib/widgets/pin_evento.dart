import 'package:flutter/material.dart';

import '../util.dart';

class PinEvento extends StatelessWidget {
  const PinEvento({super.key, this.seleccionado = false});

  final bool seleccionado;

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.location_on,
      size: seleccionado ? 46 : 40,
      color: seleccionado ? teal : terracota,
      shadows: const [Shadow(color: Color(0x40000000), blurRadius: 5, offset: Offset(0, 2))],
    );
  }
}
