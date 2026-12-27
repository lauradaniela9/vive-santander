import 'package:flutter/material.dart';

import '../api.dart';
import '../util.dart';

String portadaCategoria(String slug) {
  final s = slug.toLowerCase();
  if (s.contains('music')) return 'assets/portadas/musical.jpg';
  if (s.contains('gastron')) return 'assets/portadas/gastronomico.jpg';
  if (s.contains('deport')) return 'assets/portadas/deportivo.jpg';
  if (s.contains('turist')) return 'assets/portadas/turistico.jpg';
  if (s.contains('artesan')) return 'assets/portadas/artesanal.jpg';
  return 'assets/portadas/cultural.jpg';
}

IconData iconoCategoria(String slug) {
  final s = slug.toLowerCase();
  if (s.contains('music')) return Icons.music_note;
  if (s.contains('gastron')) return Icons.restaurant;
  if (s.contains('deport')) return Icons.directions_run;
  if (s.contains('turist')) return Icons.landscape_outlined;
  if (s.contains('artesan')) return Icons.palette_outlined;
  if (s.contains('cultur')) return Icons.theater_comedy_outlined;
  return Icons.event_outlined;
}

class PortadaEvento extends StatelessWidget {
  const PortadaEvento({super.key, required this.evento, this.borderRadius = BorderRadius.zero});

  final Evento evento;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final url = evento.imagenUrl?.trim() ?? '';
    final respaldo = portadaCategoria(evento.categoria);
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
