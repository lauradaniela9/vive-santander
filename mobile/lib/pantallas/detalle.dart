import 'package:flutter/material.dart';

import '../api.dart';
import '../sesion.dart';
import '../util.dart';
import '../widgets/boton_favorito.dart';
import '../widgets/mapa_eventos.dart';
import 'como_llegar.dart';
import 'entrar.dart';

class PantallaDetalle extends StatefulWidget {
  const PantallaDetalle({super.key, required this.eventoId});
  final int eventoId;

  @override
  State<PantallaDetalle> createState() => _PantallaDetalleState();
}

class _PantallaDetalleState extends State<PantallaDetalle> {
  Evento? _evento;
  bool _cargando = true;
  bool _reservando = false;
  String? _error;
  int _cantidad = 1;

  Api get _api => Sesion.instancia.api;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final datos = await _api.get('/eventos/${widget.eventoId}');
      if (!mounted) return;
      setState(() {
        _evento = Evento.desdeJson(Map<String, dynamic>.from(datos['evento'] as Map));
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

  Future<void> _reservar() async {
    final sesion = Sesion.instancia;
    if (!sesion.autenticado) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PantallaEntrar()));
      if (!mounted || !sesion.autenticado) return;
    }
    setState(() => _reservando = true);
    try {
      final datos = await _api.post('/eventos/${widget.eventoId}/reservas', {'cantidad': _cantidad});
      if (!mounted) return;
      final reserva = Map<String, dynamic>.from(datos['reserva'] as Map);
      await showDialog<void>(
        context: context,
        builder: (contexto) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: verde),
              SizedBox(width: 8),
              Text('Reserva confirmada'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Presenta este código el día del evento:'),
              const SizedBox(height: 12),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5EE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    reserva['codigo'] as String,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: 2, color: verde),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(contexto).pop(), child: const Text('Listo')),
          ],
        ),
      );
      _cargar();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _reservando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle del evento'),
        actions: [if (_evento != null) BotonFavorito(eventoId: widget.eventoId)],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!)))
              : _contenido(),
      bottomNavigationBar: _evento == null ? null : _barraReserva(),
    );
  }

  Widget _contenido() {
    final evento = _evento!;
    final color = colorHex(evento.categoriaColor);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [color, color.withValues(alpha: .75)]),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
                child: Text(evento.categoriaNombre.toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
              ),
              const SizedBox(height: 10),
              Text(evento.titulo,
                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, height: 1.15)),
              const SizedBox(height: 6),
              Text('${evento.lugar} · ${evento.municipio}',
                  style: const TextStyle(color: Colors.white70, fontSize: 14)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _dato(Icons.event, 'Fecha y hora', fechaLarga(evento.inicio)),
        if (evento.fin != null) _dato(Icons.schedule, 'Termina', hora12(evento.fin!)),
        _dato(Icons.place, 'Lugar', '${evento.lugar}\n${evento.direccion}'),
        _dato(Icons.people, 'Aforo', '${evento.cuposDisponibles} de ${evento.aforo} cupos disponibles'),
        _dato(Icons.payments, 'Precio', precioCOP(evento.precio)),
        const SizedBox(height: 8),
        const Text('Sobre este evento', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: azul)),
        const SizedBox(height: 6),
        Text(evento.descripcion, style: const TextStyle(fontSize: 14, height: 1.5)),
        const SizedBox(height: 16),
        const Text('Ubicación', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: azul)),
        const SizedBox(height: 8),
        MapaEventos(eventos: [evento], altura: 220),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => PantallaComoLlegar(evento: evento)),
            ),
            icon: const Icon(Icons.directions, size: 18),
            label: const Text('Cómo llegar', style: TextStyle(fontWeight: FontWeight.w700)),
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _dato(IconData icono, String titulo, String valor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 20, color: azulClaro),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo.toUpperCase(),
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.grey, letterSpacing: .8)),
                const SizedBox(height: 2),
                Text(valor, style: const TextStyle(fontSize: 14.5, height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _barraReserva() {
    final evento = _evento!;
    final agotado = evento.cuposDisponibles <= 0;
    final puede = !agotado;
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          border: Border(top: BorderSide(color: Colors.grey.shade200)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (!agotado) ...[
                  IconButton(
                    onPressed: _cantidad > 1 ? () => setState(() => _cantidad--) : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text('$_cantidad', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  IconButton(
                    onPressed: _cantidad < evento.cuposDisponibles ? () => setState(() => _cantidad++) : null,
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
                const Spacer(),
                Text(precioCOP(evento.precio * _cantidad),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: azul)),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: puede && !_reservando ? _reservar : null,
                child: _reservando
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(agotado ? 'Evento lleno' : 'Reservar mi cupo'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
