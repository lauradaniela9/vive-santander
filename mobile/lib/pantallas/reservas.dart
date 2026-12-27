import 'package:flutter/material.dart';

import '../api.dart';
import '../navegacion.dart';
import '../sesion.dart';
import '../util.dart';
import '../widgets/portada_evento.dart';
import 'entrar.dart';

class PantallaReservas extends StatefulWidget {
  const PantallaReservas({super.key});

  @override
  State<PantallaReservas> createState() => _PantallaReservasState();
}

class _PantallaReservasState extends State<PantallaReservas> {
  final _sesion = Sesion.instancia;
  List<Reserva> _reservas = [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _sesion.addListener(_alCambiarSesion);
    if (_sesion.autenticado) _cargar();
  }

  @override
  void dispose() {
    _sesion.removeListener(_alCambiarSesion);
    super.dispose();
  }

  void _alCambiarSesion() {
    if (!mounted) return;
    if (_sesion.autenticado) {
      _cargar();
    } else {
      setState(() {
        _reservas = [];
        _cargando = false;
      });
    }
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final datos = await _sesion.api.get('/mis-reservas');
      if (!mounted) return;
      setState(() {
        _reservas = (datos['reservas'] as List)
            .map((r) => Reserva.conEvento(Map<String, dynamic>.from(r as Map)))
            .toList();
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  Future<void> _cancelar(Reserva reserva) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('Cancelar reserva'),
        content: Text('¿Liberar tus ${reserva.cantidad} cupo(s) para "${reserva.evento?.titulo}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(contexto).pop(false), child: const Text('Conservar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: rojo, minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.of(contexto).pop(true),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    try {
      await _sesion.api.delete('/reservas/${reserva.id}');
      _cargar();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  List<Reserva> _proximas() {
    final ahora = DateTime.now();
    return _reservas
        .where((r) => r.estado == 'confirmada' && r.evento != null && r.evento!.inicio.isAfter(ahora))
        .toList()
      ..sort((a, b) => a.evento!.inicio.compareTo(b.evento!.inicio));
  }

  @override
  Widget build(BuildContext context) {
    if (!_sesion.autenticado) return _invitacion();
    final totalProximas = _proximas().length;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Mis reservas',
                      style: TextStyle(
                          fontSize: 30, fontWeight: FontWeight.w800, color: textoOscuro, letterSpacing: -0.6),
                    ),
                  ),
                  if (totalProximas > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: durazno, borderRadius: BorderRadius.circular(20)),
                      child: Text(
                        totalProximas == 1 ? '1 próxima' : '$totalProximas próximas',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: teal),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _cargar,
                child: _cargando
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                        ? _vistaError()
                        : _lista(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _vistaError() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 80, 20, 24),
      children: [
        const Icon(Icons.cloud_off, size: 42, color: grisSuave),
        const SizedBox(height: 12),
        Text(_error!, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        Center(child: OutlinedButton(onPressed: _cargar, child: const Text('Reintentar'))),
      ],
    );
  }

  Widget _lista() {
    final proximas = _proximas();
    final historicas = _reservas.where((r) => !proximas.contains(r)).toList();
    if (_reservas.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: bordeCalido),
            ),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(color: durazno, borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Icons.confirmation_number_outlined, size: 28, color: teal),
                ),
                const SizedBox(height: 14),
                const Text('Todavía no tienes reservas. Explora la agenda y aparta tu cupo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: grisTexto, height: 1.45)),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => indiceTab.value = tabExplorar,
                  icon: const Icon(Icons.explore_outlined, size: 18),
                  label: const Text('Explorar eventos'),
                ),
              ],
            ),
          ),
        ],
      );
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        if (proximas.isNotEmpty) ...[
          Text('Próximas (${proximas.length})',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19, color: textoOscuro)),
          const SizedBox(height: 10),
          ...proximas.map((r) => _tarjeta(r, activa: true)),
          if (historicas.isNotEmpty) const SizedBox(height: 12),
        ],
        if (historicas.isNotEmpty) ...[
          Text('Anteriores y canceladas (${historicas.length})',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19, color: textoOscuro)),
          const SizedBox(height: 10),
          ...historicas.map((r) => _tarjeta(r, activa: false)),
        ],
      ],
    );
  }

  Widget _tarjeta(Reserva reserva, {required bool activa}) {
    final evento = reserva.evento!;
    final confirmadaActiva = reserva.estado == 'confirmada' && activa;
    final estado = reserva.estado == 'confirmada' ? (activa ? 'Confirmada' : 'Asistida') : 'Cancelada';
    final Color fondoEstado;
    final Color colorEstado;
    if (confirmadaActiva) {
      fondoEstado = const Color(0xFFE8F5EE);
      colorEstado = verde;
    } else if (reserva.estado == 'confirmada') {
      fondoEstado = arena;
      colorEstado = grisTexto;
    } else {
      fondoEstado = rojo.withValues(alpha: .09);
      colorEstado = rojo;
    }
    final textoPrincipal = activa ? textoOscuro : grisTexto;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 64,
                  height: 64,
                  child: PortadaEvento(evento: evento, borderRadius: BorderRadius.circular(14)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(color: colorHex(evento.categoriaColor), shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              evento.categoriaNombre.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 10.5, fontWeight: FontWeight.w800, color: terracota, letterSpacing: .8),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(color: fondoEstado, borderRadius: BorderRadius.circular(20)),
                            child: Text(estado,
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: colorEstado)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        evento.titulo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: textoPrincipal, height: 1.2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _linea(Icons.place_outlined, '${evento.lugar} · ${evento.municipio}'),
            const SizedBox(height: 4),
            _linea(Icons.event_outlined, fechaLarga(evento.inicio)),
            const SizedBox(height: 12),
            const Divider(height: 1, thickness: 1, color: bordeCalido),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${reserva.cantidad} cupo(s) · ${precioCOP(evento.precio * reserva.cantidad)}',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textoPrincipal),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: activa ? durazno : arena,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    reserva.codigo,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                      color: activa ? teal : grisTexto,
                    ),
                  ),
                ),
              ],
            ),
            if (confirmadaActiva)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _cancelar(reserva),
                  icon: const Icon(Icons.cancel_outlined, size: 17),
                  label: const Text('Cancelar reserva'),
                  style: TextButton.styleFrom(
                    foregroundColor: rojo,
                    textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              )
            else
              const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Widget _linea(IconData icono, String texto) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icono, size: 15, color: grisSuave)),
        const SizedBox(width: 6),
        Expanded(child: Text(texto, style: const TextStyle(fontSize: 12.5, color: grisTexto, height: 1.35))),
      ],
    );
  }

  Widget _invitacion() {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Text(
                'Mis reservas',
                style: TextStyle(
                    fontSize: 30, fontWeight: FontWeight.w800, color: textoOscuro, letterSpacing: -0.6),
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(color: durazno, borderRadius: BorderRadius.circular(20)),
                            child: const Icon(Icons.confirmation_number_outlined, size: 34, color: teal),
                          ),
                          const SizedBox(height: 16),
                          const Text('Ingresa para ver tus reservas',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: textoOscuro)),
                          const SizedBox(height: 8),
                          const Text('Guarda tus códigos y administra tus cupos desde el teléfono.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13.5, color: grisTexto, height: 1.45)),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: () => Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => const PantallaEntrar())),
                              child: const Text('Ingresar'),
                            ),
                          ),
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
    );
  }
}
