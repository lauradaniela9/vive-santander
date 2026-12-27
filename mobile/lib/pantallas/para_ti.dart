import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../api.dart';
import '../sesion.dart';
import '../util.dart';
import '../widgets/evento_tarjeta.dart';
import 'detalle.dart';

class PantallaParaTi extends StatefulWidget {
  const PantallaParaTi({super.key});

  @override
  State<PantallaParaTi> createState() => _PantallaParaTiState();
}

class _PantallaParaTiState extends State<PantallaParaTi> {
  List<Evento> _recomendaciones = [];
  List<Categoria> _categorias = [];
  final Set<String> _intereses = {};
  LatLng? _centro;
  bool _cargando = true;
  String? _error;

  Api get _api => Sesion.instancia.api;

  @override
  void initState() {
    super.initState();
    _intereses.addAll(Sesion.instancia.usuario?.preferencias ?? const []);
    Sesion.instancia.addListener(_alCambiarSesion);
    _iniciar();
  }

  @override
  void dispose() {
    Sesion.instancia.removeListener(_alCambiarSesion);
    super.dispose();
  }

  void _alCambiarSesion() {
    final prefs = Sesion.instancia.usuario?.preferencias ?? const <String>[];
    final cambiaron = prefs.length != _intereses.length || !prefs.every(_intereses.contains);
    setState(() {
      _intereses
        ..clear()
        ..addAll(prefs);
    });
    if (cambiaron) _cargar();
  }

  Future<void> _iniciar() async {
    await Future.wait([_cargarCategorias(), _cargar()]);
  }

  Future<void> _cargarCategorias() async {
    try {
      final datos = await _api.get('/categorias');
      if (!mounted) return;
      setState(() {
        _categorias = (datos['categorias'] as List)
            .map((c) => Categoria.desdeJson(Map<String, dynamic>.from(c as Map)))
            .toList();
      });
    } catch (_) {}
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final query = <String, String>{};
      if (_intereses.isNotEmpty) query['categorias'] = _intereses.join(',');
      if (_centro != null) {
        query['lat'] = _centro!.latitude.toString();
        query['lng'] = _centro!.longitude.toString();
      }
      final datos = await _api.get('/recomendaciones', query);
      if (!mounted) return;
      setState(() {
        _recomendaciones = (datos['recomendaciones'] as List)
            .map((e) => Evento.desdeJson(Map<String, dynamic>.from(e as Map)))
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

  Future<void> _alternarInteres(String slug) async {
    setState(() {
      if (!_intereses.remove(slug)) _intereses.add(slug);
    });
    final sesion = Sesion.instancia;
    if (sesion.autenticado) {
      try {
        await sesion.actualizarPerfil({'preferencias': _intereses.toList()});
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No se pudieron guardar tus intereses.')),
          );
        }
      }
    }
    _cargar();
  }

  Future<void> _usarUbicacion() async {
    try {
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) permiso = await Geolocator.requestPermission();
      if (permiso == LocationPermission.denied || permiso == LocationPermission.deniedForever) {
        _avisar('Activa el permiso de ubicación para ver distancias.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      setState(() => _centro = LatLng(pos.latitude, pos.longitude));
      _cargar();
    } catch (_) {
      _avisar('No se pudo obtener tu ubicación en este dispositivo.');
    }
  }

  void _avisar(String mensaje) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _cargar,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Para ti',
                      style: TextStyle(
                          fontSize: 30, fontWeight: FontWeight.w800, color: textoOscuro, letterSpacing: -0.6),
                    ),
                  ),
                  _botonUbicacion(),
                ],
              ),
              const SizedBox(height: 14),
              _bienvenida(),
              const SizedBox(height: 16),
              _tarjetaIntereses(),
              const SizedBox(height: 22),
              _tituloRecomendados(),
              const SizedBox(height: 10),
              ..._listaRecomendaciones(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _botonUbicacion() {
    final activo = _centro != null;
    return OutlinedButton.icon(
      onPressed: _usarUbicacion,
      icon: Icon(Icons.my_location, size: 15, color: activo ? Colors.white : teal),
      label: Text(
        activo ? 'Ubicación activa' : 'Usar mi ubicación',
        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: activo ? Colors.white : teal),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: activo ? teal : Colors.white,
        side: BorderSide(color: activo ? teal : bordeCalido),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        minimumSize: const Size(0, 38),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: const StadiumBorder(),
      ),
    );
  }

  Widget _bienvenida() {
    final nombre = Sesion.instancia.usuario?.nombre.trim().split(' ').first;
    final saludo = (nombre == null || nombre.isEmpty) ? '' : 'Hola, $nombre. ';
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFBDCC4), durazno],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -10,
            bottom: -16,
            child: Icon(Icons.auto_awesome, size: 104, color: Colors.white.withValues(alpha: .4)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('HECHO PARA TI',
                    style: TextStyle(
                        fontSize: 11.5, fontWeight: FontWeight.w800, color: terracota, letterSpacing: 1.4)),
                const SizedBox(height: 6),
                const Padding(
                  padding: EdgeInsets.only(right: 28),
                  child: Text(
                    'Tu próxima experiencia en Santander',
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: textoOscuro,
                        height: 1.15,
                        letterSpacing: -0.4),
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Text(
                    '${saludo}Ordenamos la agenda según tus intereses, la cercanía y la fecha. Sin historiales raros: reglas claras de categoría, distancia y tiempo.',
                    style: TextStyle(fontSize: 13, color: grisTexto, height: 1.45),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaIntereses() {
    final activos = _intereses.length;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: durazno, borderRadius: BorderRadius.circular(11)),
                  child: const Icon(Icons.interests_outlined, size: 19, color: teal),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('Tus intereses',
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: textoOscuro)),
                ),
                if (activos > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(color: durazno, borderRadius: BorderRadius.circular(20)),
                    child: Text(activos == 1 ? '1 activo' : '$activos activos',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: teal)),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text('Toca para activar o desactivar; las recomendaciones se recalculan al instante.',
                style: TextStyle(fontSize: 12, color: grisTexto, height: 1.4)),
            if (_categorias.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _categorias.map(_chipInteres).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _chipInteres(Categoria c) {
    final elegido = _intereses.contains(c.slug);
    return FilterChip(
      label: Text(c.nombre),
      selected: elegido,
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: elegido ? FontWeight.w700 : FontWeight.w600,
        color: elegido ? Colors.white : textoOscuro,
      ),
      side: BorderSide(color: elegido ? teal : bordeCalido),
      onSelected: (_) => _alternarInteres(c.slug),
    );
  }

  Widget _tituloRecomendados() {
    final total = _recomendaciones.length;
    return Row(
      children: [
        const Expanded(
          child: Text('Recomendados para ti',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: textoOscuro)),
        ),
        if (!_cargando && _error == null && total > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: durazno, borderRadius: BorderRadius.circular(20)),
            child: Text(total == 1 ? '1 plan' : '$total planes',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: teal)),
          ),
      ],
    );
  }

  List<Widget> _listaRecomendaciones() {
    if (_error != null) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 28),
          child: Column(
            children: [
              const Icon(Icons.cloud_off, size: 42, color: grisSuave),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _cargar, child: const Text('Reintentar')),
            ],
          ),
        ),
      ];
    }
    if (_cargando) {
      return const [
        Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator())),
      ];
    }
    if (_recomendaciones.isEmpty) {
      return [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 26),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: bordeCalido),
          ),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: durazno, borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.auto_awesome_outlined, size: 26, color: teal),
              ),
              const SizedBox(height: 12),
              const Text('Aún no hay eventos próximos para recomendar.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: grisTexto, height: 1.4)),
            ],
          ),
        ),
      ];
    }
    return _recomendaciones
        .map((e) => EventoTarjeta(
              evento: e,
              motivos: true,
              alTocar: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => PantallaDetalle(eventoId: e.id)))
                  .then((_) => _cargar()),
            ))
        .toList();
  }
}
