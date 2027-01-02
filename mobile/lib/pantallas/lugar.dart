import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../api.dart';
import '../util.dart';
import '../widgets/lugar_turistico.dart';
import '../widgets/pin_evento.dart';
import 'como_llegar.dart';

class PantallaLugar extends StatelessWidget {
  const PantallaLugar({super.key, required this.lugar});

  final LugarTuristico lugar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _cabecera(context),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _etiqueta(
                      icono: iconoTematica(lugar.tematica),
                      texto: nombreTematica(lugar.tematica),
                      fondo: teal,
                      colorTexto: Colors.white,
                    ),
                    _etiqueta(
                      icono: Icons.place_outlined,
                      texto: lugar.municipio,
                      fondo: durazno,
                      colorTexto: textoOscuro,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  lugar.nombre,
                  style: const TextStyle(
                      fontSize: 27, fontWeight: FontWeight.w800, color: textoOscuro, height: 1.15, letterSpacing: -0.4),
                ),
                if (lugar.distanciaKm != null) ...[
                  const SizedBox(height: 8),
                  Text(distanciaTexto(lugar.distanciaKm),
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: teal)),
                ],
                const SizedBox(height: 12),
                Text(lugar.descripcion, style: const TextStyle(fontSize: 14.5, height: 1.55, color: textoOscuro)),
                if (lugar.direccion.trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.location_on_outlined, size: 18, color: teal),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          lugar.direccion,
                          style: const TextStyle(fontSize: 14, height: 1.45, color: textoOscuro),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                const _TituloSeccion('Ubicación'),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SizedBox(
                    height: 210,
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: LatLng(lugar.lat, lugar.lng),
                        initialZoom: 13.2,
                        minZoom: 5,
                        maxZoom: 17,
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                        ),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'co.edu.uts.guanego_movil',
                        ),
                        MarkerLayer(markers: [
                          Marker(
                            point: LatLng(lugar.lat, lugar.lng),
                            width: 46,
                            height: 46,
                            alignment: Alignment.topCenter,
                            child: PinEvento(
                              seleccionado: true,
                              icono: iconoTematica(lugar.tematica),
                              color: verde,
                            ),
                          ),
                        ]),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  '© colaboradores de OpenStreetMap',
                  style: TextStyle(fontSize: 11.5, color: grisSuave, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => PantallaComoLlegar(lugar: lugar)),
                    ),
                    icon: const Icon(Icons.navigation, size: 18),
                    label: const Text('Iniciar ruta'),
                    style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                  ),
                ),
                const SizedBox(height: 18),
                const _TituloSeccion('Datos del lugar'),
                const SizedBox(height: 10),
                _tarjetaDatos(),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: arena,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: bordeCalido),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, size: 18, color: terracota),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Los horarios, el acceso y las tarifas pueden cambiar. Confirma con la fuente citada antes de viajar.',
                          style: TextStyle(fontSize: 13, height: 1.45, color: textoOscuro),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _cabecera(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFBDCC4), durazno],
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 190,
          child: Stack(
            fit: StackFit.expand,
            children: [
              PortadaLugar(lugar: lugar),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x24000000), Color(0x00000000), Color(0x55FFF6ED)],
                    stops: [0, .5, 1],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                top: 12,
                child: Tooltip(
                  message: 'Volver',
                  child: Material(
                    color: Colors.white,
                    shape: const StadiumBorder(side: BorderSide(color: bordeCalido)),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.of(context).maybePop(),
                      child: const Padding(
                        padding: EdgeInsets.fromLTRB(14, 9, 18, 9),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.arrow_back, size: 18, color: textoOscuro),
                            SizedBox(width: 6),
                            Text('Volver',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textoOscuro)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _etiqueta({
    required IconData icono,
    required String texto,
    required Color fondo,
    required Color colorTexto,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 14, color: colorTexto),
          const SizedBox(width: 5),
          Text(texto, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: colorTexto)),
        ],
      ),
    );
  }

  Widget _tarjetaDatos() {
    final filas = <(IconData, String, String)>[
      (Icons.place_outlined, 'Municipio', lugar.municipio),
      (iconoTematica(lugar.tematica), 'Temática', nombreTematica(lugar.tematica)),
      (Icons.explore_outlined, 'Coordenadas', '${lugar.lat.toStringAsFixed(5)}, ${lugar.lng.toStringAsFixed(5)}'),
      (Icons.link, 'Fuente', lugar.fuenteUrl.isEmpty ? lugar.fuente : '${lugar.fuente} · ${lugar.fuenteUrl}'),
    ];
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: bordeCalido),
      ),
      child: Column(
        children: [
          for (var i = 0; i < filas.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: bordeCalido),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(filas[i].$1, size: 18, color: teal),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(filas[i].$2,
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: grisSuave)),
                        const SizedBox(height: 2),
                        Text(filas[i].$3,
                            style: const TextStyle(
                                fontSize: 13.5, fontWeight: FontWeight.w600, color: textoOscuro, height: 1.35)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TituloSeccion extends StatelessWidget {
  const _TituloSeccion(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Text(texto, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: textoOscuro));
  }
}
