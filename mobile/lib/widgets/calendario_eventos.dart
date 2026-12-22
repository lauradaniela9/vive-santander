import 'package:flutter/material.dart';

import '../api.dart';
import '../util.dart';
import 'evento_tarjeta.dart';

const _diasSemana = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

DateTime _soloDia(DateTime fecha) => DateTime(fecha.year, fecha.month, fecha.day);

class CalendarioEventos extends StatefulWidget {
  const CalendarioEventos({super.key, required this.eventos, required this.alTocar});

  final List<Evento> eventos;
  final ValueChanged<Evento> alTocar;

  @override
  State<CalendarioEventos> createState() => _CalendarioEventosState();
}

class _CalendarioEventosState extends State<CalendarioEventos> {
  late DateTime _mes;
  DateTime? _dia;

  Map<DateTime, List<Evento>> get _porDia {
    final mapa = <DateTime, List<Evento>>{};
    for (final evento in widget.eventos) {
      mapa.putIfAbsent(_soloDia(evento.inicio), () => []).add(evento);
    }
    for (final lista in mapa.values) {
      lista.sort((a, b) => a.inicio.compareTo(b.inicio));
    }
    return mapa;
  }

  @override
  void initState() {
    super.initState();
    final ahora = DateTime.now();
    _mes = DateTime(ahora.year, ahora.month);
    _irAlPrimerEvento();
  }

  @override
  void didUpdateWidget(covariant CalendarioEventos oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.eventos == widget.eventos) return;
    final mapa = _porDia;
    if (_dia != null && mapa.containsKey(_dia)) return;
    final enMes = mapa.keys.where((d) => d.year == _mes.year && d.month == _mes.month).toList()..sort();
    _dia = enMes.isEmpty ? null : enMes.first;
  }

  void _irAlPrimerEvento() {
    if (widget.eventos.isEmpty) return;
    final primero = widget.eventos
        .map((e) => _soloDia(e.inicio))
        .reduce((a, b) => a.isBefore(b) ? a : b);
    _mes = DateTime(primero.year, primero.month);
    _dia = primero;
  }

  void _cambiarMes(int delta) {
    final nuevo = DateTime(_mes.year, _mes.month + delta);
    final diasMes = _porDia.keys.where((d) => d.year == nuevo.year && d.month == nuevo.month).toList()..sort();
    setState(() {
      _mes = nuevo;
      _dia = diasMes.isEmpty ? null : diasMes.first;
    });
  }

  @override
  Widget build(BuildContext context) {
    final mapa = _porDia;
    final primerDia = DateTime(_mes.year, _mes.month);
    final diasEnMes = DateTime(_mes.year, _mes.month + 1, 0).day;
    final huecos = primerDia.weekday - 1;
    final filas = ((huecos + diasEnMes) / 7).ceil();
    final hoy = _soloDia(DateTime.now());
    final delDia = _dia == null ? const <Evento>[] : (mapa[_dia] ?? const <Evento>[]);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: bordeCalido),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => _cambiarMes(-1),
                    icon: const Icon(Icons.chevron_left, color: teal),
                    tooltip: 'Mes anterior',
                  ),
                  Expanded(
                    child: Text(
                      mesYAnio(_mes),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: teal),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _cambiarMes(1),
                    icon: const Icon(Icons.chevron_right, color: teal),
                    tooltip: 'Mes siguiente',
                  ),
                ],
              ),
              Row(
                children: _diasSemana
                    .map((d) => Expanded(
                          child: Center(
                            child: Text(d,
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: grisSuave)),
                          ),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 4),
              for (var fila = 0; fila < filas; fila++)
                Row(
                  children: [
                    for (var col = 0; col < 7; col++)
                      _celda(fila * 7 + col, huecos, diasEnMes, mapa, hoy),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_dia == null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                widget.eventos.isEmpty
                    ? 'No hay eventos para mostrar en el calendario.'
                    : 'No hay eventos en este mes con los filtros actuales.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: grisTexto, fontSize: 13.5, fontWeight: FontWeight.w600, height: 1.4),
              ),
            ),
          )
        else ...[
          Row(
            children: [
              const Icon(Icons.event_note, size: 18, color: tealClaro),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  fechaDia(_dia!),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: teal),
                ),
              ),
              Text('${delDia.length} evento${delDia.length == 1 ? '' : 's'}',
                  style: const TextStyle(fontSize: 12, color: grisTexto)),
            ],
          ),
          const SizedBox(height: 8),
          if (delDia.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text('No hay eventos este día.',
                    style: const TextStyle(color: grisTexto, fontSize: 13.5, fontWeight: FontWeight.w600)),
              ),
            )
          else
            ...delDia.map((e) => EventoTarjeta(evento: e, alTocar: () => widget.alTocar(e))),
        ],
      ],
    );
  }

  Widget _celda(int indice, int huecos, int diasEnMes, Map<DateTime, List<Evento>> mapa, DateTime hoy) {
    final numero = indice - huecos + 1;
    if (numero < 1 || numero > diasEnMes) return const Expanded(child: SizedBox(height: 46));
    final fecha = DateTime(_mes.year, _mes.month, numero);
    final eventos = mapa[fecha] ?? const <Evento>[];
    final seleccionado = _dia == fecha;
    final esHoy = fecha == hoy;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: InkWell(
          key: ValueKey('calendario-dia-$numero'),
          borderRadius: BorderRadius.circular(10),
          onTap: () => setState(() => _dia = fecha),
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              color: seleccionado ? teal : (esHoy ? durazno : null),
              borderRadius: BorderRadius.circular(10),
              border: esHoy && !seleccionado ? Border.all(color: tealClaro) : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$numero',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: eventos.isEmpty ? FontWeight.w500 : FontWeight.w800,
                    color: seleccionado ? Colors.white : (eventos.isEmpty ? grisSuave : textoOscuro),
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: eventos
                      .take(3)
                      .map((e) => Container(
                            width: 5,
                            height: 5,
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            decoration: BoxDecoration(
                              color: seleccionado ? Colors.white : colorHex(e.categoriaColor),
                              shape: BoxShape.circle,
                            ),
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
