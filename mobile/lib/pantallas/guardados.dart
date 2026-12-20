import 'package:flutter/material.dart';

import '../api.dart';
import '../sesion.dart';
import '../util.dart';
import '../widgets/evento_tarjeta.dart';
import 'detalle.dart';
import 'entrar.dart';

class PantallaGuardados extends StatefulWidget {
  const PantallaGuardados({super.key});

  @override
  State<PantallaGuardados> createState() => _PantallaGuardadosState();
}

class _PantallaGuardadosState extends State<PantallaGuardados> {
  final _sesion = Sesion.instancia;
  List<Evento> _eventos = [];
  bool _cargando = false;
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
    if (!_sesion.autenticado) {
      setState(() {
        _eventos = [];
        _cargando = false;
        _error = null;
      });
      return;
    }
    if (_eventos.isEmpty) {
      if (!_cargando && _error == null) _cargar();
      return;
    }
    setState(() => _eventos.removeWhere((e) => !_sesion.esFavorito(e.id)));
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final datos = await _sesion.api.get('/favoritos');
      if (!mounted) return;
      final lista = (datos['favoritos'] as List?) ?? const [];
      setState(() {
        _eventos = lista.map((e) => Evento.desdeJson(Map<String, dynamic>.from(e as Map))).toList();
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

  Future<void> _abrir(Evento evento) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PantallaDetalle(eventoId: evento.id)),
    );
    if (mounted && _sesion.autenticado) _cargar();
  }

  @override
  Widget build(BuildContext context) {
    if (!_sesion.autenticado) return _invitacion();
    return Scaffold(
      appBar: AppBar(title: const Text('Guardados')),
      body: RefreshIndicator(
        onRefresh: _cargar,
        child: _cargando && _eventos.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : _error != null && _eventos.isEmpty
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
    if (_eventos.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 100),
          Icon(Icons.favorite_border, size: 54, color: azulClaro),
          SizedBox(height: 12),
          Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                'Todavía no has guardado eventos. Toca el corazón de un evento para encontrarlo aquí.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, height: 1.4),
              ),
            ),
          ),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Eventos guardados (${_eventos.length})',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: azul)),
        const SizedBox(height: 10),
        ..._eventos.map((e) => EventoTarjeta(evento: e, alTocar: () => _abrir(e))),
      ],
    );
  }

  Widget _invitacion() {
    return Scaffold(
      appBar: AppBar(title: const Text('Guardados')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.favorite_border, size: 56, color: azulClaro),
              const SizedBox(height: 14),
              const Text('Ingresa para ver tus guardados',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: azul)),
              const SizedBox(height: 6),
              const Text('Marca eventos con el corazón y encuéntralos aquí para reservar después.',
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
