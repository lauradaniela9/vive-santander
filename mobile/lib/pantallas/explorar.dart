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
        .then((_) => _cargarEventos());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [azul, Color(0xFF1C4E71)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Vive Santander',
                      style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  const Text('Eventos y turismo en el departamento',
                      style: TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _busqueda,
                    onChanged: _buscarConRetraso,
                    onSubmitted: (_) => _cargarEventos(),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Busca por evento, lugar o municipio',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: _usarUbicacion,
                        icon: const Icon(Icons.my_location, size: 18, color: Colors.white),
                        label: Text(
                          _centro == null ? 'Cerca de mí' : 'Ubicación activa',
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white38),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                      ),
                      const SizedBox(width: 10),
                      if (_centro != null)
                        IconButton(
                          onPressed: () {
                            setState(() {
                              _centro = null;
                              _radioKm = null;
                              _orden = 'fecha';
                            });
                            _cargarEventos();
                          },
                          icon: const Icon(Icons.close, color: Colors.white70),
                          tooltip: 'Quitar ubicación',
                        ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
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
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _resumen,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                    ),
                  ),
                  Badge(
                    isLabelVisible: _hayFiltros,
                    backgroundColor: azulClaro,
                    child: IconButton(
                      onPressed: _abrirFiltros,
                      icon: const Icon(Icons.tune),
                      tooltip: 'Filtros y orden',
                    ),
                  ),
                  IconButton(
                    onPressed: _cargando
                        ? null
                        : () => setState(() {
                              _verMapa = !_verMapa;
                              if (_verMapa) _verCalendario = false;
                            }),
                    icon: Icon(_verMapa ? Icons.view_list : Icons.map_outlined),
                    tooltip: _verMapa ? 'Ver lista' : 'Ver mapa',
                  ),
                  IconButton(
                    onPressed: _cargando
                        ? null
                        : () => setState(() {
                              _verCalendario = !_verCalendario;
                              if (_verCalendario) _verMapa = false;
                            }),
                    icon: Icon(_verCalendario ? Icons.calendar_month : Icons.calendar_month_outlined),
                    tooltip: _verCalendario ? 'Ver lista' : 'Ver calendario',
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

  Widget _contenido() {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 42, color: Colors.grey),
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
      return const Center(child: Text('No encontramos eventos con esos filtros.'));
    }
    if (_verMapa) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: MapaEventos(eventos: _eventos, alTocar: _abrir, altura: double.infinity),
      );
    }
    if (_verCalendario) {
      return RefreshIndicator(
        onRefresh: _cargarEventos,
        child: CalendarioEventos(eventos: _eventos, alTocar: _abrir),
      );
    }
    return RefreshIndicator(
      onRefresh: _cargarEventos,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: _eventos.length,
        itemBuilder: (_, i) => EventoTarjeta(evento: _eventos[i], alTocar: () => _abrir(_eventos[i])),
      ),
    );
  }
}
