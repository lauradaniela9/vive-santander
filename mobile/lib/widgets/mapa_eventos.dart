import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../api.dart';
import 'pin_evento.dart';
import 'portada_evento.dart';

class MapaEventos extends StatelessWidget {
  const MapaEventos({super.key, required this.eventos, this.alTocar, this.altura = 260});

  final List<Evento> eventos;
  final void Function(Evento)? alTocar;
  final double altura;

  @override
  Widget build(BuildContext context) {
    final centro = eventos.isEmpty
        ? const LatLng(6.55, -73.13)
        : LatLng(eventos.first.lat, eventos.first.lng);
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: altura,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: centro,
            initialZoom: eventos.isEmpty ? 8.2 : 9.3,
            interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'co.edu.uts.vive_santander_movil',
            ),
            MarkerLayer(
              markers: eventos
                  .map((e) => Marker(
                        point: LatLng(e.lat, e.lng),
                        width: 44,
                        height: 44,
                        alignment: Alignment.topCenter,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => alTocar?.call(e),
                          child: PinEvento(icono: iconoCategoria(e.categoria)),
                        ),
                      ))
                  .toList(),
            ),
            ExpandableAttributionLayer(
              initialExpansionDuration: Duration.zero,
              expandedBuilder: (context) => const Text('© colaboradores de OpenStreetMap'),
            ),
          ],
        ),
      ),
    );
  }
}
