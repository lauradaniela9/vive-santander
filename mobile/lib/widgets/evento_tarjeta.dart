import 'package:flutter/material.dart';

import '../api.dart';
import '../util.dart';
import 'boton_favorito.dart';

class EventoTarjeta extends StatelessWidget {
  const EventoTarjeta({super.key, required this.evento, required this.alTocar, this.motivos = false});

  final Evento evento;
  final VoidCallback alTocar;
  final bool motivos;

  @override
  Widget build(BuildContext context) {
    final color = colorHex(evento.categoriaColor);
    final ocupacion = evento.aforo > 0 ? evento.reservados / evento.aforo : 0.0;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: Container(
          decoration: BoxDecoration(border: Border(left: BorderSide(color: color, width: 5))),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 52,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: arena,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: [
                        Text(fechaCorta(evento.inicio).split(' ')[0],
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: azul)),
                        Text(fechaCorta(evento.inicio).split(' ')[1],
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: azulClaro)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                evento.categoriaNombre.toUpperCase(),
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color, letterSpacing: .6),
                              ),
                            ),
                            if (evento.score != null)
                              Text('${evento.score!.round()} pts',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: azulClaro)),
                            const SizedBox(width: 4),
                            BotonFavorito(eventoId: evento.id),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(evento.titulo,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: azul)),
                        const SizedBox(height: 4),
                        Text('${evento.lugar} · ${evento.municipio}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(fechaLarga(evento.inicio), style: TextStyle(fontSize: 12.5, color: Colors.grey.shade800)),
              if (evento.distanciaKm != null) ...[
                const SizedBox(height: 2),
                Text(distanciaTexto(evento.distanciaKm), style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
              ],
              if (motivos && evento.motivos.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: evento.motivos
                      .map((m) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF2FA),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(m, style: const TextStyle(fontSize: 11, color: azul, fontWeight: FontWeight.w600)),
                          ))
                      .toList(),
                ),
              ],
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: ocupacion.clamp(0, 1).toDouble(),
                  minHeight: 5,
                  backgroundColor: Colors.grey.shade200,
                  color: color,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      evento.cuposDisponibles > 0
                          ? '${evento.cuposDisponibles} cupos disponibles'
                          : 'Sin cupos disponibles',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                    ),
                  ),
                  Text(precioCOP(evento.precio),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: evento.precio > 0 ? azul : verde,
                      )),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
