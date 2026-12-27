import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../api.dart';
import '../sesion.dart';
import '../util.dart';
import '../widgets/pin_evento.dart';
import '../widgets/portada_evento.dart';
import 'detalle.dart';

class PantallaMapa extends StatefulWidget {
  const PantallaMapa({super.key});

  @override
  State<PantallaMapa> createState() => _PantallaMapaState();
}

class _PantallaMapaState extends State<PantallaMapa> {
  final _busqueda = TextEditingController();
  final _mapa = MapController();
  Timer? _debounce;
  List<Evento> _eventos = [];
  List<Categoria> _categorias = [];
  String? _categoria;
  bool _estaSemana = false;
  LatLng? _ubicacion;
  bool _cargando = true;
  bool _ubicando = false;
  bool _listo = false;
  int? _seleccionado;
  String? _error;

  Api get _api => Sesion.instancia.api;

  @override
  void initState() {
    super.initState();
    _cargarCategorias();
    _cargarEventos();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _busqueda.dispose();
    _mapa.dispose();
    super.dispose();
  }

  Evento? get _eventoSeleccionado {
    for (final e in _eventos) {
      if (e.id == _seleccionado) return e;
    }
    return null;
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
    } catch (_) {
      // Las categorías son un filtro opcional del mapa.
    }
  }

  String _fechaApi(DateTime fecha) =>
      '${fecha.year.toString().padLeft(4, '0')}-${fecha.month.toString().padLeft(2, '0')}-${fecha.day.toString().padLeft(2, '0')}';

  Future<void> _cargarEventos() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final query = <String, String>{};
      final texto = _busqueda.text.trim();
      if (texto.isNotEmpty) query['q'] = texto;
      if (_categoria != null) query['categoria'] = _categoria!;
      if (_estaSemana) {
        final ahora = DateTime.now();
        query['desde'] = ahora.toUtc().toIso8601String();
        query['hasta'] = _fechaApi(ahora.add(const Duration(days: 7)));
      }
      if (_ubicacion != null) {
        query['lat'] = _ubicacion!.latitude.toString();
        query['lng'] = _ubicacion!.longitude.toString();
        query['radio'] = '10';
        query['orden'] = 'distancia';
      }
      final datos = await _api.get('/eventos', query);
      if (!mounted) return;
      final lista = (datos['eventos'] as List)
          .map((e) => Evento.desdeJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      setState(() {
        _eventos = lista;
        _cargando = false;
        if (_seleccionado == null || !lista.any((e) => e.id == _seleccionado)) {
          _seleccionado = lista.isEmpty ? null : lista.first.id;
        }
      });
      _ajustarCamara();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  void _buscarConRetraso(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _cargarEventos);
  }

  void _ajustarCamara() {
    if (!_listo) return;
    final tamano = MediaQuery.of(context).size;
    var arriba = 170.0;
    var abajo = 210.0;
    final maximo = tamano.height * 0.55;
    if (arriba + abajo > maximo) {
      final factor = maximo / (arriba + abajo);
      arriba *= factor;
      abajo *= factor;
    }
    final lados = tamano.width < 380 ? 32.0 : 48.0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_listo) return;
      final puntos = <LatLng>[
        for (final e in _eventos) LatLng(e.lat, e.lng),
        ?_ubicacion,
      ];
      if (puntos.isEmpty) return;
      if (puntos.length == 1) {
        _mapa.move(puntos.first, 12.5);
        return;
      }
      _mapa.fitCamera(CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(puntos),
        padding: EdgeInsets.fromLTRB(lados, arriba, lados, abajo),
        maxZoom: 13,
      ));
    });
  }

  Future<void> _alternarCercaDeMi() async {
    if (_ubicacion != null) {
      setState(() => _ubicacion = null);
      _cargarEventos();
      return;
    }
    if (_ubicando) return;
    setState(() => _ubicando = true);
    try {
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied || permiso == LocationPermission.deniedForever) {
        _avisar('Activa el permiso de ubicación para ver eventos a 10 km a la redonda.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() => _ubicacion = LatLng(pos.latitude, pos.longitude));
      _cargarEventos();
      _ajustarCamara();
    } catch (_) {
      _avisar('No se pudo obtener tu ubicación en este dispositivo.');
    } finally {
      if (mounted) setState(() => _ubicando = false);
    }
  }

  void _avisar(String mensaje) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Future<void> _centrarEnMiUbicacion() async {
    if (_ubicacion != null) {
      _mapa.move(_ubicacion!, 13.5);
      return;
    }
    await _alternarCercaDeMi();
  }

  void _alternarCategoria(String slug) {
    setState(() => _categoria = _categoria == slug ? null : slug);
    _cargarEventos();
  }

  void _alternarSemana() {
    setState(() => _estaSemana = !_estaSemana);
    _cargarEventos();
  }

  void _abrir(Evento evento) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => PantallaDetalle(eventoId: evento.id)))
        .then((_) => _cargarEventos());
  }

  List<Marker> _marcadores({required bool seleccionados}) {
    final lista = <Marker>[];
    for (final e in _eventos) {
      final esSeleccionado = e.id == _seleccionado;
      if (esSeleccionado != seleccionados) continue;
      final tamano = esSeleccionado ? 46.0 : 40.0;
      lista.add(Marker(
        point: LatLng(e.lat, e.lng),
        width: tamano,
        height: tamano,
        alignment: Alignment.topCenter,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _seleccionado = e.id),
          child: PinEvento(seleccionado: esSeleccionado, icono: iconoCategoria(e.categoria)),
        ),
      ));
    }
    return lista;
  }

  @override
  Widget build(BuildContext context) {
    final seleccionado = _eventoSeleccionado;
    final sinResultados = !_cargando && _error == null && _eventos.isEmpty;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapa,
              options: MapOptions(
                initialCenter: _ubicacion ?? const LatLng(6.55, -73.13),
                initialZoom: 8.6,
                minZoom: 5,
                maxZoom: 17,
                onMapReady: () {
                  _listo = true;
                  _ajustarCamara();
                },
                interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'co.edu.uts.vive_santander_movil',
                ),
                if (_ubicacion != null)
                  MarkerLayer(markers: [
                    Marker(
                      point: _ubicacion!,
                      width: 24,
                      height: 24,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xFF2E6BFF),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 4)],
                        ),
                      ),
                    ),
                  ]),
                if (_eventos.isNotEmpty) MarkerLayer(markers: _marcadores(seleccionados: false)),
                if (seleccionado != null) MarkerLayer(markers: _marcadores(seleccionados: true)),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _busqueda,
                      onChanged: _buscarConRetraso,
                      onSubmitted: (_) => _cargarEventos(),
                      textInputAction: TextInputAction.search,
                      decoration: const InputDecoration(
                        hintText: 'Buscar en el mapa',
                        prefixIcon: Icon(Icons.search, color: grisSuave, size: 21),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 40,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          Tooltip(
                            message: _ubicacion == null
                                ? 'Ver eventos a 10 km de tu ubicación'
                                : 'Quitar mi ubicación',
                            child: _chip(
                              texto: '10 km',
                              icono: Icons.my_location,
                              seleccionado: _ubicacion != null,
                              alTocar: _alternarCercaDeMi,
                            ),
                          ),
                          _chip(texto: 'Esta semana', seleccionado: _estaSemana, alTocar: _alternarSemana),
                          ..._categorias.map((c) => _chip(
                                texto: c.nombre,
                                seleccionado: _categoria == c.slug,
                                alTocar: () => _alternarCategoria(c.slug),
                              )),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_cargando)
            const Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 10)],
                ),
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.6)),
                ),
              ),
            ),
          if (_error != null)
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 28),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: bordeCalido),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 36, color: grisSuave),
                    const SizedBox(height: 10),
                    Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.5, color: textoOscuro)),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: _cargarEventos, child: const Text('Reintentar')),
                  ],
                ),
              ),
            ),
          if (sinResultados)
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 28),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: bordeCalido),
                ),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.location_off_outlined, size: 36, color: grisSuave),
                    SizedBox(height: 10),
                    Text(
                      'No hay eventos para mostrar en el mapa.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: textoOscuro),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Cambia la búsqueda o quita algún filtro.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: grisTexto),
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(padding: const EdgeInsets.only(bottom: 8), child: _botonUbicacion()),
                ),
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 6),
                  child: Text(
                    '© colaboradores de OpenStreetMap',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF3F5157),
                      fontWeight: FontWeight.w600,
                      shadows: [Shadow(color: Colors.white, blurRadius: 4)],
                    ),
                  ),
                ),
                if (seleccionado != null) _tarjetaPrevia(seleccionado),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip({
    required String texto,
    required bool seleccionado,
    required VoidCallback alTocar,
    IconData? icono,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icono != null) ...[
              Icon(icono, size: 15, color: seleccionado ? Colors.white : teal),
              const SizedBox(width: 4),
            ],
            Text(texto),
          ],
        ),
        selected: seleccionado,
        onSelected: (_) => alTocar(),
      ),
    );
  }

  Widget _botonUbicacion() {
    return Tooltip(
      message: 'Centrar en mi ubicación',
      child: Material(
        color: Colors.white,
        elevation: 2,
        shadowColor: const Color(0x33000000),
        shape: const CircleBorder(side: BorderSide(color: bordeCalido)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _ubicando ? null : _centrarEnMiUbicacion,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: _ubicando
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4))
                  : const Icon(Icons.my_location, size: 21, color: teal),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tarjetaPrevia(Evento evento) {
    final detalle = <String>[
      fechaCortaHora(evento.inicio),
      if (evento.distanciaKm != null) distanciaTexto(evento.distanciaKm),
    ].join(' · ');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: bordeCalido),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 18, offset: Offset(0, 6))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
                    Text(
                      evento.titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: textoOscuro, height: 1.2),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      detalle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: grisTexto),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => _abrir(evento),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Ver detalle'),
            ),
          ),
        ],
      ),
    );
  }
}
