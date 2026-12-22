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
    final total = _eventos.length;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _botonVolver(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Guardados',
                          style: TextStyle(
                              fontSize: 30, fontWeight: FontWeight.w800, color: textoOscuro, letterSpacing: -0.6),
                        ),
                      ),
                      if (!_cargando && _error == null && total > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: durazno, borderRadius: BorderRadius.circular(20)),
                          child: Text(total == 1 ? '1 evento' : '$total eventos',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: teal)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _cargar,
                child: _cargando && _eventos.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null && _eventos.isEmpty
                        ? _vistaError()
                        : _lista(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _botonVolver() {
    return Tooltip(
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
                Text('Volver', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textoOscuro)),
              ],
            ),
          ),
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
    if (_eventos.isEmpty) {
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
                  child: const Icon(Icons.favorite_border, size: 28, color: teal),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Todavía no has guardado eventos. Toca el corazón de un evento para encontrarlo aquí.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: grisTexto, height: 1.45),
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
        Text('Eventos guardados (${_eventos.length})',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19, color: textoOscuro)),
        const SizedBox(height: 10),
        ..._eventos.map((e) => EventoTarjeta(evento: e, alTocar: () => _abrir(e))),
      ],
    );
  }

  Widget _invitacion() {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _botonVolver(),
                  const SizedBox(height: 12),
                  const Text(
                    'Guardados',
                    style: TextStyle(
                        fontSize: 30, fontWeight: FontWeight.w800, color: textoOscuro, letterSpacing: -0.6),
                  ),
                ],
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
                            child: const Icon(Icons.favorite_border, size: 34, color: teal),
                          ),
                          const SizedBox(height: 16),
                          const Text('Ingresa para ver tus guardados',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: textoOscuro)),
                          const SizedBox(height: 8),
                          const Text(
                            'Marca eventos con el corazón y encuéntralos aquí para reservar después.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13.5, color: grisTexto, height: 1.45),
                          ),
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
