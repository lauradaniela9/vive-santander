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
    final ocupacion = evento.aforo > 0 ? evento.reservados / evento.aforo : 0.0;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _MiniaturaCategoria(nombre: evento.categoriaNombre),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                evento.categoriaNombre.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 10.5, fontWeight: FontWeight.w800, color: terracota, letterSpacing: .8),
                              ),
                            ),
                            if (evento.score != null)
                              Text('${evento.score!.round()} pts',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: tealClaro)),
                            const SizedBox(width: 2),
                            BotonFavorito(eventoId: evento.id),
                          ],
                        ),
                        Text(
                          evento.titulo,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 16.5, fontWeight: FontWeight.w800, color: textoOscuro, height: 1.2),
                        ),
                        const SizedBox(height: 4),
                        Text(fechaLarga(evento.inicio),
                            style: const TextStyle(fontSize: 12.5, color: grisTexto)),
                        const SizedBox(height: 2),
                        Text('${evento.lugar} · ${evento.municipio}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5, color: grisTexto)),
                        if (evento.distanciaKm != null) ...[
                          const SizedBox(height: 2),
                          Text(distanciaTexto(evento.distanciaKm),
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: teal)),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (motivos && evento.motivos.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: evento.motivos
                      .map((m) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(
                              color: durazno,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(m, style: const TextStyle(fontSize: 11, color: teal, fontWeight: FontWeight.w700)),
                          ))
                      .toList(),
                ),
              ],
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: ocupacion.clamp(0, 1).toDouble(),
                  minHeight: 6,
                  backgroundColor: durazno,
                  color: teal,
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
                      style: TextStyle(
                          fontSize: 12,
                          color: evento.cuposDisponibles > 0 ? grisTexto : terracota,
                          fontWeight: evento.cuposDisponibles > 0 ? FontWeight.w500 : FontWeight.w700),
                    ),
                  ),
                  Text(precioCOP(evento.precio),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: evento.precio > 0 ? teal : verde,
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

class _MiniaturaCategoria extends StatelessWidget {
  const _MiniaturaCategoria({required this.nombre});

  final String nombre;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 74,
      height: 74,
      padding: const EdgeInsets.all(8),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: durazno, borderRadius: BorderRadius.circular(16)),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          nombre.toUpperCase(),
          maxLines: 1,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: terracota, letterSpacing: .5),
        ),
      ),
    );
  }
}
