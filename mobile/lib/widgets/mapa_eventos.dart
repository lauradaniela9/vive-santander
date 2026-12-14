import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../api.dart';
import '../util.dart';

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
      borderRadius: BorderRadius.circular(14),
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
                        width: 40,
                        height: 40,
                        child: GestureDetector(
                          onTap: () => alTocar?.call(e),
                          child: Container(
                            decoration: BoxDecoration(
                              color: colorHex(e.categoriaColor),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                            ),
                            child: const Icon(Icons.event, color: Colors.white, size: 18),
                          ),
                        ),
                      ))
                  .toList(),
            ),
            ExpandableAttributionLayer(
              initialExpansionDuration: Duration.zero,
              expandedBuilder: (context) => const Text('© OpenStreetMap contributors'),
            ),
          ],
        ),
      ),
    );
  }
}
