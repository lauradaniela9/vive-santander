import 'package:flutter/material.dart';

import '../api.dart';
import '../sesion.dart';
import '../util.dart';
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
          FilledButton(onPressed: () => Navigator.of(contexto).pop(true), child: const Text('Sí, cancelar')),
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

  @override
  Widget build(BuildContext context) {
    if (!_sesion.autenticado) return _invitacion();
    return Scaffold(
      appBar: AppBar(title: const Text('Mis reservas')),
      body: RefreshIndicator(
        onRefresh: _cargar,
        child: _cargando
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ListView(children: [
                    const SizedBox(height: 80),
                    Center(child: Text(_error!)),
                    const SizedBox(height: 12),
                    Center(child: OutlinedButton(onPressed: _cargar, child: const Text('Reintentar'))),
                  ])
                : _lista(),
      ),
    );
  }

  Widget _lista() {
    final ahora = DateTime.now();
    final proximas = _reservas
        .where((r) => r.estado == 'confirmada' && r.evento != null && r.evento!.inicio.isAfter(ahora))
        .toList()
      ..sort((a, b) => a.evento!.inicio.compareTo(b.evento!.inicio));
    final historicas = _reservas.where((r) => !proximas.contains(r)).toList();
    if (_reservas.isEmpty) {
      return ListView(children: const [
        SizedBox(height: 120),
        Center(child: Text('Todavía no tienes reservas. Explora la agenda y aparta tu cupo.')),
      ]);
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (proximas.isNotEmpty) ...[
          Text('Próximas (${proximas.length})', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: azul)),
          const SizedBox(height: 10),
          ...proximas.map((r) => _tarjeta(r, activa: true)),
          const SizedBox(height: 10),
        ],
        if (historicas.isNotEmpty) ...[
          Text('Anteriores y canceladas (${historicas.length})',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: azul)),
          const SizedBox(height: 10),
          ...historicas.map((r) => _tarjeta(r, activa: false)),
        ],
      ],
    );
  }

  Widget _tarjeta(Reserva reserva, {required bool activa}) {
    final evento = reserva.evento!;
    final color = colorHex(evento.categoriaColor);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(border: Border(left: BorderSide(color: color, width: 5))),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(evento.categoriaNombre.toUpperCase(),
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: reserva.estado == 'confirmada' && activa ? const Color(0xFFE8F5EE) : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    reserva.estado == 'confirmada' ? (activa ? 'Confirmada' : 'Asistida') : 'Cancelada',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: reserva.estado == 'confirmada' && activa ? verde : Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(evento.titulo, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: azul)),
            const SizedBox(height: 4),
            Text('${evento.lugar} · ${evento.municipio}', style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
            const SizedBox(height: 6),
            Text(fechaLarga(evento.inicio), style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text('${reserva.cantidad} cupo(s) · ${precioCOP(evento.precio * reserva.cantidad)}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: const Color(0xFFF5F1E8), borderRadius: BorderRadius.circular(8)),
                  child: Text(reserva.codigo,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 1, color: azul)),
                ),
              ],
            ),
            if (activa && reserva.estado == 'confirmada') ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => _cancelar(reserva),
                  child: const Text('Cancelar reserva', style: TextStyle(color: rojo)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _invitacion() {
    return Scaffold(
      appBar: AppBar(title: const Text('Mis reservas')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.confirmation_number_outlined, size: 56, color: azulClaro),
              const SizedBox(height: 14),
              const Text('Ingresa para ver tus reservas',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: azul)),
              const SizedBox(height: 6),
              const Text('Guarda tus códigos y administra tus cupos desde el teléfono.',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PantallaEntrar())),
                child: const Text('Ingresar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
