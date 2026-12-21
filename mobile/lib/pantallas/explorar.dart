import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../api.dart';
import '../sesion.dart';
import '../util.dart';
import '../widgets/calendario_eventos.dart';
import '../widgets/evento_tarjeta.dart';
import '../widgets/filtros_explorar.dart';
import '../widgets/mapa_eventos.dart';
import 'detalle.dart';

class PantallaExplorar extends StatefulWidget {
  const PantallaExplorar({super.key});

  @override
  State<PantallaExplorar> createState() => _PantallaExplorarState();
}

class _PantallaExplorarState extends State<PantallaExplorar> {
  final _busqueda = TextEditingController();
  Timer? _debounce;
  List<Evento> _eventos = [];
  List<Evento> _paraTi = [];
  List<Categoria> _categorias = [];
  List<MapEntry<String, int>> _municipios = [];
  String? _categoria;
  String? _municipio;
  double? _radioKm;
  String _orden = 'fecha';
  LatLng? _centro;
  bool _cargando = true;
  bool _verMapa = false;
  bool _verCalendario = false;
  String? _error;

  Api get _api => Sesion.instancia.api;

  @override
  void initState() {
    super.initState();
    _cargarFiltros();
    _cargarEventos();
    _cargarParaTi();
  }

  Future<void> _cargarFiltros() async {
    await Future.wait([_cargarCategorias(), _cargarMunicipios()]);
  }

  Future<void> _cargarMunicipios() async {
    try {
      final datos = await _api.get('/municipios');
      if (!mounted) return;
      setState(() {
        _municipios = (datos['municipios'] as List).map((m) {
          final mapa = Map<String, dynamic>.from(m as Map);
          return MapEntry('${mapa['municipio']}', (mapa['eventos'] as num?)?.toInt() ?? 0);
        }).toList();
      });
    } catch (_) {
      // Los municipios son un filtro opcional; si fallan, se puede explorar igual.
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _busqueda.dispose();
    super.dispose();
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
      // Las categorías son un filtro opcional; si fallan, se puede explorar igual.
    }
  }

  Future<void> _cargarEventos() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final query = <String, String>{'orden': _orden};
      if (_busqueda.text.trim().isNotEmpty) query['q'] = _busqueda.text.trim();
      if (_categoria != null) query['categoria'] = _categoria!;
      if (_municipio != null) query['municipio'] = _municipio!;
      if (_centro != null) {
        query['lat'] = _centro!.latitude.toString();
        query['lng'] = _centro!.longitude.toString();
        if (_radioKm != null) query['radio'] = _radioKm!.toString();
      }
      final datos = await _api.get('/eventos', query);
      if (!mounted) return;
      setState(() {
        _eventos = (datos['eventos'] as List)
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

  Future<void> _cargarParaTi() async {
    try {
      final query = <String, String>{};
      final intereses = Sesion.instancia.usuario?.preferencias ?? const <String>[];
      if (intereses.isNotEmpty) query['categorias'] = intereses.join(',');
      if (_centro != null) {
        query['lat'] = _centro!.latitude.toString();
        query['lng'] = _centro!.longitude.toString();
      }
      final datos = await _api.get('/recomendaciones', query);
      if (!mounted) return;
      setState(() {
        _paraTi = (datos['recomendaciones'] as List)
            .map((e) => Evento.desdeJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      });
    } catch (_) {
      // La sección Para ti es un apoyo; si falla, la lista principal sigue funcionando.
    }
  }

  Future<void> _recargar() async {
    await Future.wait([_cargarEventos(), _cargarParaTi()]);
  }

  void _buscarConRetraso(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _cargarEventos);
  }

  Future<void> _usarUbicacion() async {
    try {
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied || permiso == LocationPermission.deniedForever) {
        _avisar('Activa el permiso de ubicación para ordenar por cercanía.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      setState(() {
        _centro = LatLng(pos.latitude, pos.longitude);
        _orden = 'distancia';
      });
      _cargarEventos();
      _cargarParaTi();
    } catch (_) {
      _avisar('No se pudo obtener tu ubicación en este dispositivo.');
    }
  }

  void _avisar(String mensaje) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensaje)));
  }

  bool get _hayFiltros => _orden != 'fecha' || _municipio != null || _radioKm != null;

  String get _resumen {
    if (_cargando) return 'Cargando eventos…';
    final partes = <String>['${_eventos.length} eventos'];
    if (_municipio != null) partes.add(_municipio!);
    if (_radioKm != null) partes.add('radio ${_radioKm!.round()} km');
    if (_orden == 'precio') partes.add('por precio');
    if (_orden == 'distancia') partes.add('más cercanos');
    return partes.join(' · ');
  }

  String get _tituloSeccion => _verMapa ? 'Mapa' : 'Calendario';

  String get _etiquetaUbicacion {
    if (_centro == null) return 'Cerca de ti';
    if (_radioKm == null) return 'Cerca de ti · activa';
    return 'Cerca de ti · ${_radioKm!.round()} km';
  }

  Future<void> _abrirFiltros() async {
    final resultado = await abrirHojaFiltros(
      context,
      actuales: FiltrosExplorar(orden: _orden, municipio: _municipio, radioKm: _radioKm),
      municipios: _municipios,
      hayUbicacion: _centro != null,
    );
    if (resultado == null || !mounted) return;
    setState(() {
      _orden = resultado.orden;
      _municipio = resultado.municipio;
      _radioKm = resultado.radioKm;
    });
    _cargarEventos();
  }

  void _abrir(Evento evento) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => PantallaDetalle(eventoId: evento.id)))
        .then((_) => _recargar());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 16, 0),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Explora',
                      style: TextStyle(
                          fontSize: 30, fontWeight: FontWeight.w800, color: textoOscuro, letterSpacing: -0.6),
                    ),
                  ),
                  _botonUbicacion(),
                  if (_centro != null)
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _centro = null;
                          _radioKm = null;
                          _orden = 'fecha';
                        });
                        _cargarEventos();
                        _cargarParaTi();
                      },
                      icon: const Icon(Icons.close, size: 20, color: grisSuave),
                      tooltip: 'Quitar ubicación',
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: TextField(
                controller: _busqueda,
                onChanged: _buscarConRetraso,
                onSubmitted: (_) => _cargarEventos(),
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Buscar eventos o lugares',
                  prefixIcon: Icon(Icons.search, color: grisSuave, size: 21),
                ),
              ),
            ),
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
                children: [
                  ChoiceChip(
                    label: const Text('Todas'),
                    selected: _categoria == null,
                    onSelected: (_) {
                      setState(() => _categoria = null);
                      _cargarEventos();
                    },
                  ),
                  const SizedBox(width: 8),
                  ..._categorias.map((c) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c.nombre),
                          selected: _categoria == c.slug,
                          onSelected: (v) {
                            setState(() => _categoria = v ? c.slug : null);
                            _cargarEventos();
                          },
                        ),
                      )),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 12, 4),
              child: Row(
                children: [
                  Expanded(
                    child: (_verMapa || _verCalendario)
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _tituloSeccion,
                                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: textoOscuro),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                _resumen,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: grisSuave),
                              ),
                            ],
                          )
                        : Text(
                            _resumen,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: grisSuave),
                          ),
                  ),
                  Badge(
                    isLabelVisible: _hayFiltros,
                    backgroundColor: terracota,
                    child: _botonHerramienta(
                      icono: Icons.tune,
                      tooltip: 'Filtros y orden',
                      onPressed: _abrirFiltros,
                    ),
                  ),
                  const SizedBox(width: 6),
                  _botonHerramienta(
                    icono: _verMapa ? Icons.view_list : Icons.map_outlined,
                    tooltip: _verMapa ? 'Ver lista' : 'Ver mapa',
                    onPressed: _cargando
                        ? null
                        : () => setState(() {
                              _verMapa = !_verMapa;
                              if (_verMapa) _verCalendario = false;
                            }),
                  ),
                  const SizedBox(width: 6),
                  _botonHerramienta(
                    icono: _verCalendario ? Icons.calendar_month : Icons.calendar_month_outlined,
                    tooltip: _verCalendario ? 'Ver lista' : 'Ver calendario',
                    onPressed: _cargando
                        ? null
                        : () => setState(() {
                              _verCalendario = !_verCalendario;
                              if (_verCalendario) _verMapa = false;
                            }),
                  ),
                ],
              ),
            ),
            Expanded(child: _contenido()),
          ],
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
        _etiquetaUbicacion,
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

  Widget _botonHerramienta({required IconData icono, required String tooltip, VoidCallback? onPressed}) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icono, size: 21),
      tooltip: tooltip,
      color: teal,
      style: IconButton.styleFrom(
        backgroundColor: Colors.white,
        side: const BorderSide(color: bordeCalido),
        minimumSize: const Size(40, 40),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }

  Widget _contenido() {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 42, color: grisSuave),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _cargarEventos, child: const Text('Reintentar')),
            ],
          ),
        ),
      );
    }
    if (_cargando && _eventos.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_eventos.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 32),
          child: Text('No encontramos eventos con esos filtros.', textAlign: TextAlign.center),
        ),
      );
    }
    if (_verMapa) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: MapaEventos(eventos: _eventos, alTocar: _abrir, altura: double.infinity),
      );
    }
    if (_verCalendario) {
      return RefreshIndicator(
        onRefresh: _recargar,
        child: CalendarioEventos(eventos: _eventos, alTocar: _abrir),
      );
    }
    return RefreshIndicator(
      onRefresh: _recargar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
        children: [
          if (_paraTi.isNotEmpty) ...[
            const Text('Para ti',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: textoOscuro)),
            const SizedBox(height: 10),
            SizedBox(
              height: 200,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.zero,
                itemCount: _paraTi.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, i) => _TarjetaParaTi(evento: _paraTi[i], alTocar: () => _abrir(_paraTi[i])),
              ),
            ),
            const SizedBox(height: 16),
          ],
          const Text('Próximos eventos',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: textoOscuro)),
          const SizedBox(height: 10),
          ..._eventos.map((e) => EventoTarjeta(evento: e, alTocar: () => _abrir(e))),
        ],
      ),
    );
  }
}

class _TarjetaParaTi extends StatelessWidget {
  const _TarjetaParaTi({required this.evento, required this.alTocar});

  final Evento evento;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final motivos = evento.motivos;
    final linea = <String>[
      motivos.isNotEmpty ? motivos.first : 'Recomendado para ti',
      if (evento.distanciaKm != null && !motivos.any((m) => m.contains('km'))) distanciaTexto(evento.distanciaKm),
    ].join(' · ');
    return SizedBox(
      width: 244,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alTocar,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 84,
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                alignment: Alignment.topLeft,
                decoration: const BoxDecoration(color: durazno),
                child: const Text(
                  'PARA TI',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: terracota, letterSpacing: .8),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        evento.titulo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w800, color: textoOscuro, height: 1.2),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        fechaCortaHora(evento.inicio),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: grisTexto),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        linea,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: teal),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
