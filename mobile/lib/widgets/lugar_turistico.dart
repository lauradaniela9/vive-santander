import 'package:flutter/material.dart';

import '../api.dart';
import '../util.dart';
import 'portada_evento.dart';

IconData iconoTematica(String tematica) {
  switch (tematica.toLowerCase()) {
    case 'patrimonio':
      return Icons.account_balance_outlined;
    case 'aventura':
      return Icons.hiking;
    case 'mirador':
      return Icons.photo_camera_outlined;
    case 'naturaleza':
      return Icons.forest_outlined;
    default:
      return Icons.forest_outlined;
  }
}

String nombreTematica(String tematica) {
  switch (tematica.toLowerCase()) {
    case 'patrimonio':
      return 'Patrimonio';
    case 'aventura':
      return 'Aventura';
    case 'mirador':
      return 'Mirador';
    case 'naturaleza':
      return 'Naturaleza';
    default:
      return capitalizar(tematica);
  }
}

String portadaTematica(String tematica) {
  switch (tematica.toLowerCase()) {
    case 'patrimonio':
      return portadaCategoria('cultural');
    case 'aventura':
      return portadaCategoria('deportivo');
    case 'mirador':
      return portadaCategoria('turistico');
    case 'naturaleza':
    default:
      return portadaCategoria('turistico');
  }
}

class PortadaLugar extends StatelessWidget {
  const PortadaLugar({super.key, required this.lugar, this.borderRadius = BorderRadius.zero});

  final LugarTuristico lugar;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final url = lugar.imagenUrl?.trim() ?? '';
    final respaldo = portadaTematica(lugar.tematica);
    Widget imagen = Image.asset(respaldo, fit: BoxFit.cover);
    if (url.startsWith('http')) {
      imagen = Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Image.asset(respaldo, fit: BoxFit.cover),
      );
    }
    return ClipRRect(
      borderRadius: borderRadius,
      child: ColoredBox(color: durazno, child: SizedBox.expand(child: imagen)),
    );
  }
}

class TarjetaLugar extends StatelessWidget {
  const TarjetaLugar({super.key, required this.lugar, required this.alTocar});

  final LugarTuristico lugar;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alTocar,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 88,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PortadaLugar(lugar: lugar),
                    Positioned(
                      left: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .92),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(iconoTematica(lugar.tematica), size: 12, color: teal),
                            const SizedBox(width: 4),
                            Text(
                              nombreTematica(lugar.tematica).toUpperCase(),
                              style: const TextStyle(
                                  fontSize: 10, fontWeight: FontWeight.w800, color: teal, letterSpacing: .6),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lugar.nombre,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 14.5, fontWeight: FontWeight.w800, color: textoOscuro, height: 1.18),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          const Icon(Icons.place_outlined, size: 13, color: grisSuave),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              lugar.municipio,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600, color: grisTexto),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
