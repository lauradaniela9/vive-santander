import 'package:flutter/material.dart';

import '../api.dart';
import '../sesion.dart';
import '../util.dart';
import '../widgets/boton_favorito.dart';
import '../widgets/mapa_eventos.dart';
import '../widgets/portada_evento.dart';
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
              Expanded(child: Text('Reserva confirmada')),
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
                    color: durazno,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    reserva['codigo'] as String,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: 2, color: teal),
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
      body: _cargando
          ? _conVolver(const Center(child: CircularProgressIndicator()))
          : _error != null
              ? _conVolver(Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!))))
              : _contenido(),
      bottomNavigationBar: _evento == null ? null : _barraReserva(),
    );
  }

  Widget _conVolver(Widget hijo) {
    return SafeArea(
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: _botonVolver()),
          ),
          Expanded(child: hijo),
        ],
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

  Widget _contenido() {
    final evento = _evento!;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _cabecera(evento),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(color: teal, borderRadius: BorderRadius.circular(20)),
                child: Text(evento.categoriaNombre,
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 14),
              Text(
                evento.titulo,
                style: const TextStyle(
                    fontSize: 29, fontWeight: FontWeight.w800, color: textoOscuro, height: 1.15, letterSpacing: -0.5),
              ),
              const SizedBox(height: 12),
              Text(fechaCortaHora(evento.inicio), style: const TextStyle(fontSize: 15, color: grisTexto, height: 1.5)),
              Text('${evento.lugar}, ${evento.municipio}',
                  style: const TextStyle(fontSize: 15, color: grisTexto, height: 1.5)),
              if (evento.distanciaKm != null)
                Text(distanciaTexto(evento.distanciaKm), style: const TextStyle(fontSize: 15, color: grisTexto, height: 1.5)),
              const SizedBox(height: 18),
              _tarjetaCupos(evento),
              const SizedBox(height: 18),
              Text(evento.descripcion, style: const TextStyle(fontSize: 14.5, height: 1.55, color: textoOscuro)),
              const SizedBox(height: 24),
              const _TituloSeccion('Detalles del evento'),
              const SizedBox(height: 10),
              _tarjetaDatos(evento),
              const SizedBox(height: 24),
              const _TituloSeccion('Ubicación'),
              const SizedBox(height: 10),
              MapaEventos(eventos: [evento], altura: 220),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => PantallaComoLlegar(evento: evento)),
                  ),
                  icon: const Icon(Icons.directions, size: 18),
                  label: const Text('Cómo llegar'),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _cabecera(Evento evento) {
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
          height: 200,
          child: Stack(
            fit: StackFit.expand,
            children: [
              PortadaEvento(evento: evento),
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
              Positioned(left: 16, top: 12, child: _botonVolver()),
              Positioned(
                right: 14,
                top: 8,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: bordeCalido),
                  ),
                  child: BotonFavorito(eventoId: evento.id),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tarjetaCupos(Evento evento) {
    final fraccion = evento.aforo > 0 ? evento.cuposDisponibles / evento.aforo : 0.0;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: bordeCalido),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Cupos disponibles',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textoOscuro)),
              ),
              Text('${evento.cuposDisponibles} de ${evento.aforo}',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textoOscuro)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: fraccion.clamp(0, 1).toDouble(),
              minHeight: 9,
              backgroundColor: arena,
              color: teal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaDatos(Evento evento) {
    final filas = <Widget>[
      _dato(Icons.event, 'Fecha y hora', fechaLarga(evento.inicio)),
      if (evento.fin != null) _dato(Icons.schedule, 'Termina', hora12(evento.fin!)),
      _dato(Icons.place, 'Lugar', '${evento.lugar}\n${evento.direccion}'),
      _dato(Icons.people, 'Aforo', '${evento.cuposDisponibles} de ${evento.aforo} cupos disponibles'),
      _dato(Icons.payments, 'Precio', precioCOP(evento.precio)),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: bordeCalido),
      ),
      child: Column(
        children: [
          for (var i = 0; i < filas.length; i++) ...[
            if (i > 0) const Divider(height: 1, thickness: 1, color: bordeCalido),
            filas[i],
          ],
        ],
      ),
    );
  }

  Widget _dato(IconData icono, String titulo, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: durazno, borderRadius: BorderRadius.circular(12)),
            child: Icon(icono, size: 20, color: teal),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo.toUpperCase(),
                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: grisSuave, letterSpacing: .8)),
                const SizedBox(height: 3),
                Text(valor, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: textoOscuro, height: 1.35)),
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
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: bordeCalido)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!agotado)
              Row(
                children: [
                  const Text('Personas',
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: textoOscuro)),
                  const Spacer(),
                  _paso(Icons.remove, 'Quitar una persona',
                      _cantidad > 1 && !_reservando ? () => setState(() => _cantidad--) : null),
                  SizedBox(
                    width: 42,
                    child: Center(
                      child: Text('$_cantidad',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textoOscuro)),
                    ),
                  ),
                  _paso(Icons.add, 'Agregar una persona',
                      _cantidad < evento.cuposDisponibles && !_reservando ? () => setState(() => _cantidad++) : null),
                ],
              )
            else
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Sin cupos disponibles',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: terracota)),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(agotado ? 'Precio' : 'Total',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: grisTexto)),
                const Spacer(),
                Text(precioCOP(evento.precio * _cantidad),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: teal)),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: puede && !_reservando ? _reservar : null,
                child: _reservando
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(agotado ? 'Evento lleno' : 'Reservar mi cupo'),
              ),
            ),
            const SizedBox(height: 8),
            const Text('La reserva no incluye pagos.', style: TextStyle(fontSize: 12, color: grisSuave)),
          ],
        ),
      ),
    );
  }

  Widget _paso(IconData icono, String tooltip, VoidCallback? alPulsar) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(side: BorderSide(color: bordeCalido)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alPulsar,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icono, size: 20, color: alPulsar == null ? grisSuave.withValues(alpha: .45) : textoOscuro),
          ),
        ),
      ),
    );
  }
}

class _TituloSeccion extends StatelessWidget {
  const _TituloSeccion(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Text(
        texto,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: teal),
      );
}
