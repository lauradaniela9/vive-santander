import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../api.dart';
import '../rutas.dart';
import '../util.dart';
import '../widgets/lugar_turistico.dart';

class PantallaComoLlegar extends StatefulWidget {
  const PantallaComoLlegar({super.key, this.evento, this.lugar, this.calcularRuta = calcularRutaConTexto})
      : assert((evento == null) != (lugar == null), 'Indica un evento o un lugar turístico, pero no ambos.');

  final Evento? evento;
  final LugarTuristico? lugar;
  final CalculadoraRuta calcularRuta;

  @override
  State<PantallaComoLlegar> createState() => _PantallaComoLlegarState();
}

class _PantallaComoLlegarState extends State<PantallaComoLlegar> {
  static const _radioLlegada = 30.0;
  static const _distanciaRecalculo = 60.0;

  final _mapa = MapController();
  final _origenCtrl = TextEditingController();

  LatLng? _origen;
  String? _etiquetaOrigen;
  Ruta? _ruta;
  List<Lugar> _lugares = const [];
  String? _cargando;
  String? _errorRuta;
  String? _avisoLugares;
  bool _buscandoLugares = false;
  bool _mapaListo = false;
  bool _navegando = false;
  bool _llegada = false;
  bool _recalculando = false;
  StreamSubscription<Position>? _posiciones;
  int _solicitud = 0;
  int _busqueda = 0;

  bool get _esLugar => widget.lugar != null;

  LatLng get _destino {
    final lugar = widget.lugar;
    if (lugar != null) return LatLng(lugar.lat, lugar.lng);
    final evento = widget.evento!;
    return LatLng(evento.lat, evento.lng);
  }

  String get _tituloDestino => widget.lugar?.nombre ?? widget.evento!.lugar;

  String get _subtituloDestino {
    final lugar = widget.lugar;
    if (lugar != null) return '${nombreTematica(lugar.tematica)} · ${lugar.municipio}';
    final evento = widget.evento!;
    return '${evento.direccion} · ${evento.municipio}';
  }

  IconData get _iconoDestino {
    final lugar = widget.lugar;
    return lugar != null ? iconoTematica(lugar.tematica) : Icons.event_outlined;
  }

  IconData get _iconoMarcador {
    final lugar = widget.lugar;
    return lugar != null ? iconoTematica(lugar.tematica) : Icons.event;
  }

  Color get _colorDestino => widget.evento != null ? colorHex(widget.evento!.categoriaColor) : verde;

  String get _nombreDestino => _esLugar ? 'el lugar turístico' : 'el evento';

  String get _yaEnDestino => _esLugar ? 'Ya estás en el lugar' : 'Ya estás en el lugar del evento';

  String get _tituloLlegada => _esLugar ? 'Has llegado al lugar' : 'Has llegado al evento';

  @override
  void dispose() {
    _detenerSeguimiento();
    _mapa.dispose();
    _origenCtrl.dispose();
    super.dispose();
  }

  void _avisar(String mensaje) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensaje)));
  }

  void _detener(String mensaje) {
    if (!mounted) return;
    setState(() {
      _cargando = null;
      _errorRuta = mensaje;
    });
  }

  Future<({LatLng? punto, String? error})> _obtenerUbicacion() async {
    try {
      final servicioActivo = await Geolocator.isLocationServiceEnabled();
      if (!servicioActivo) {
        return (punto: null, error: 'Activa la ubicación (GPS) de tu celular e inténtalo de nuevo.');
      }
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied || permiso == LocationPermission.deniedForever) {
        return (
          punto: null,
          error: 'Permiso de ubicación denegado. Actívalo en los ajustes del celular o escribe una dirección.',
        );
      }
      final posicion = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 25)),
      );
      return (punto: LatLng(posicion.latitude, posicion.longitude), error: null);
    } catch (_) {
      return (
        punto: null,
        error: 'No se pudo obtener tu ubicación. Revisa que el GPS esté activo o escribe una dirección.',
      );
    }
  }

  Future<void> _usarMiUbicacion() async {
    FocusScope.of(context).unfocus();
    final solicitud = ++_solicitud;
    _busqueda++;
    setState(() {
      _origen = null;
      _etiquetaOrigen = null;
      _ruta = null;
      _cargando = 'Obteniendo tu ubicación…';
      _errorRuta = null;
      _lugares = const [];
      _avisoLugares = null;
      _buscandoLugares = false;
    });
    final resultado = await _obtenerUbicacion();
    if (!mounted || solicitud != _solicitud) return;
    final punto = resultado.punto;
    if (punto == null) {
      _detener(resultado.error!);
      return;
    }
    await _trazar(punto, 'Tu ubicación actual');
  }

  Future<void> _buscarDireccion() async {
    final texto = _origenCtrl.text.trim();
    if (texto.isEmpty) {
      _avisar('Escribe una dirección o un lugar de referencia.');
      return;
    }
    FocusScope.of(context).unfocus();
    final busqueda = ++_busqueda;
    setState(() {
      _buscandoLugares = true;
      _lugares = const [];
      _avisoLugares = null;
      _errorRuta = null;
    });
    try {
      final lugares = await buscarLugares(texto);
      if (!mounted || busqueda != _busqueda) return;
      setState(() {
        _buscandoLugares = false;
        _lugares = lugares;
        _avisoLugares = lugares.isEmpty
            ? 'No encontramos esa dirección. Prueba con el municipio o un lugar de referencia.'
            : null;
      });
    } on RutaError catch (e) {
      if (!mounted || busqueda != _busqueda) return;
      setState(() {
        _buscandoLugares = false;
        _avisoLugares = e.mensaje;
      });
    }
  }

  void _elegirLugar(Lugar lugar) {
    FocusScope.of(context).unfocus();
    _origenCtrl.text = lugar.nombre;
    _origenCtrl.selection = TextSelection.collapsed(offset: lugar.nombre.length);
    _trazar(lugar.punto, lugar.nombre);
  }

  Future<void> _trazar(LatLng origen, String etiqueta) async {
    final solicitud = ++_solicitud;
    _busqueda++;
    setState(() {
      _origen = origen;
      _etiquetaOrigen = etiqueta;
      _ruta = null;
      _lugares = const [];
      _avisoLugares = null;
      _buscandoLugares = false;
      _errorRuta = null;
      _cargando = 'Calculando recorrido…';
    });
    try {
      final ruta = await widget.calcularRuta(
        origen: origen,
        destino: _destino,
        etiquetaOrigen: etiqueta,
        destinoTexto: _nombreDestino,
      );
      if (!mounted || solicitud != _solicitud) return;
      setState(() {
        _ruta = ruta;
        _cargando = null;
      });
      _encuadrar([...ruta.puntos, origen, _destino]);
    } on RutaError catch (e) {
      if (!mounted || solicitud != _solicitud) return;
      _detener(e.mensaje);
    } catch (_) {
      if (!mounted || solicitud != _solicitud) return;
      _detener('No se pudo calcular el recorrido. Inténtalo de nuevo.');
    }
  }

  Future<void> _iniciarRuta() async {
    if (_ruta == null || _navegando || _cargando != null) return;
    FocusScope.of(context).unfocus();
    final solicitud = ++_solicitud;
    _busqueda++;
    setState(() {
      _cargando = 'Iniciando ruta…';
      _errorRuta = null;
      _lugares = const [];
      _avisoLugares = null;
      _buscandoLugares = false;
    });
    final resultado = await _obtenerUbicacion();
    if (!mounted || solicitud != _solicitud) return;
    final origen = resultado.punto;
    if (origen == null) {
      setState(() => _cargando = null);
      _avisar(resultado.error!);
      return;
    }
    final cerca = _distanciaAlDestino(origen) <= _radioLlegada;
    Ruta? ruta;
    if (!cerca) {
      try {
        ruta = await widget.calcularRuta(
          origen: origen,
          destino: _destino,
          etiquetaOrigen: 'Tu ubicación actual',
          destinoTexto: _nombreDestino,
        );
      } on RutaError catch (e) {
        if (!mounted || solicitud != _solicitud) return;
        setState(() => _cargando = null);
        _avisar(e.mensaje);
        return;
      } catch (_) {
        if (!mounted || solicitud != _solicitud) return;
        setState(() => _cargando = null);
        _avisar('No se pudo iniciar la ruta. Revisa tu conexión e inténtalo de nuevo.');
        return;
      }
      if (!mounted || solicitud != _solicitud) return;
    }
    _origenCtrl.clear();
    setState(() {
      _cargando = null;
      _origen = origen;
      _etiquetaOrigen = 'Tu ubicación actual';
      if (ruta != null) _ruta = ruta;
      _navegando = !cerca;
      _llegada = cerca;
    });
    _seguirUsuario(origen);
    if (_navegando) _escucharPosicion();
  }

  void _escucharPosicion() {
    _detenerSeguimiento();
    _posiciones = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 15),
    ).listen(_alMoverme, onError: (_) => _senalPerdida());
  }

  void _detenerSeguimiento() {
    _posiciones?.cancel();
    _posiciones = null;
    _recalculando = false;
  }

  void _senalPerdida() {
    _detenerSeguimiento();
    if (!mounted || !_navegando) return;
    _avisar('La señal de ubicación está inestable. Seguimos intentando.');
    Future<void>.delayed(const Duration(seconds: 3), () {
      if (mounted && _navegando && _posiciones == null) _escucharPosicion();
    });
  }

  void _alMoverme(Position posicion) {
    if (!mounted || !_navegando) return;
    final punto = LatLng(posicion.latitude, posicion.longitude);
    if (_distanciaAlDestino(punto) <= _radioLlegada) {
      _llegar(punto);
      return;
    }
    final ruta = _ruta;
    final movido = ruta == null ||
        Geolocator.distanceBetween(punto.latitude, punto.longitude, ruta.origen.latitude, ruta.origen.longitude) >
            _distanciaRecalculo;
    setState(() {
      _origen = punto;
      _etiquetaOrigen = 'Tu ubicación actual';
    });
    _seguirUsuario(punto);
    if (movido) _recalcularRuta(punto);
  }

  Future<void> _recalcularRuta(LatLng origen) async {
    if (_recalculando) return;
    _recalculando = true;
    final solicitud = ++_solicitud;
    try {
      final ruta = await widget.calcularRuta(
        origen: origen,
        destino: _destino,
        etiquetaOrigen: 'Tu ubicación actual',
        destinoTexto: _nombreDestino,
      );
      if (!mounted || solicitud != _solicitud || !_navegando) return;
      setState(() => _ruta = ruta);
      if (ruta.distanciaMetros <= _radioLlegada) _llegar(origen);
    } catch (_) {
      // Se conserva la ruta anterior; el siguiente movimiento vuelve a intentar el cálculo.
    } finally {
      _recalculando = false;
    }
  }

  void _llegar(LatLng punto) {
    _detenerSeguimiento();
    if (!mounted) return;
    setState(() {
      _origen = punto;
      _etiquetaOrigen = 'Tu ubicación actual';
      _navegando = false;
      _llegada = true;
      _cargando = null;
    });
    _seguirUsuario(punto);
  }

  void _finalizarRuta() {
    _detenerSeguimiento();
    if (!mounted) return;
    setState(() {
      final llego = _llegada;
      _navegando = false;
      _llegada = false;
      _cargando = null;
      if (llego) {
        _ruta = null;
        _origen = null;
        _etiquetaOrigen = null;
        _origenCtrl.clear();
      }
    });
  }

  double _distanciaAlDestino(LatLng punto) =>
      Geolocator.distanceBetween(punto.latitude, punto.longitude, _destino.latitude, _destino.longitude);

  void _seguirUsuario(LatLng punto) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_mapaListo) return;
      final zoom = _mapa.camera.zoom;
      _mapa.move(punto, zoom < 16 ? 16 : zoom);
    });
  }

  void _reintentar() {
    final origen = _origen;
    final etiqueta = _etiquetaOrigen;
    if (origen == null || etiqueta == null) return;
    _trazar(origen, etiqueta);
  }

  void _encuadrar(List<LatLng> puntos) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_mapaListo) return;
      _mapa.fitCamera(CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(puntos),
        padding: const EdgeInsets.all(48),
        maxZoom: 15.5,
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    final titulo = _navegando ? 'En ruta' : _llegada ? 'Llegaste' : 'Cómo llegar';
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  _botonVolver(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      titulo,
                      style: const TextStyle(
                          fontSize: 28, fontWeight: FontWeight.w800, color: textoOscuro, letterSpacing: -0.5),
                    ),
                  ),
                ],
              ),
            ),
            if (!_navegando && !_llegada) _panel(),
            Expanded(child: _mapaWidget()),
            if (_navegando) _panelNavegacion(),
            if (_llegada) _panelLlegada(),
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

  Widget _panel() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: bordeCalido),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: durazno, borderRadius: BorderRadius.circular(11)),
                  child: Icon(_iconoDestino, size: 19, color: teal),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_tituloDestino,
                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: textoOscuro)),
                      const SizedBox(height: 1),
                      Text(_subtituloDestino,
                          style: const TextStyle(fontSize: 12.5, color: grisTexto)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _origenCtrl,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _buscarDireccion(),
              style: const TextStyle(fontSize: 15, color: textoOscuro),
              decoration: InputDecoration(
                hintText: 'Escribe una dirección, barrio o lugar',
                prefixIcon: const Icon(Icons.trip_origin, size: 20, color: tealClaro),
                suffixIcon: _buscandoLugares
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    : IconButton(
                        icon: const Icon(Icons.search, color: teal),
                        tooltip: 'Buscar dirección',
                        onPressed: _buscarDireccion,
                      ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _cargando != null ? null : _usarMiUbicacion,
                icon: const Icon(Icons.my_location, size: 18),
                label: const Text('Usar mi ubicación actual'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
              ),
            ),
            if (_avisoLugares != null) ...[
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(Icons.info_outline, size: 15, color: grisSuave),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(_avisoLugares!,
                        style: const TextStyle(fontSize: 12.5, color: grisTexto, height: 1.35)),
                  ),
                ],
              ),
            ],
            if (_lugares.isNotEmpty) ...[
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 180),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: _lugares.length,
                  separatorBuilder: (_, _) => const Divider(height: 1, thickness: 1, color: bordeCalido),
                  itemBuilder: (_, i) {
                    final lugar = _lugares[i];
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                      leading: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(color: durazno, borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.place_outlined, color: teal, size: 18),
                      ),
                      title: Text(lugar.nombre,
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: textoOscuro)),
                      subtitle: Text(
                        lugar.direccion,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: grisTexto),
                      ),
                      trailing: const Icon(Icons.chevron_right, size: 20, color: grisSuave),
                      onTap: () => _elegirLugar(lugar),
                    );
                  },
                ),
              ),
            ],
          ],
          ),
        ),
      ),
    );
  }

  Widget _panelNavegacion() {
    final ruta = _ruta;
    final restante = ruta != null
        ? '${distanciaRuta(ruta.distanciaMetros)} · ${duracionRuta(ruta.duracionSegundos)} en carro'
        : 'Calculando recorrido…';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: bordeCalido),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: teal, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.navigation, size: 20, color: Colors.white),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('EN RUTA',
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: teal, letterSpacing: .8)),
                    const SizedBox(height: 2),
                    Text(restante,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textoOscuro)),
                    const SizedBox(height: 1),
                    Text('Hasta $_tituloDestino',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: grisTexto)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _finalizarRuta,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: const Text('Finalizar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _panelLlegada() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: bordeCalido),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: verde.withValues(alpha: .14), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.flag, size: 20, color: verde),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_tituloLlegada,
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: verde)),
                    const SizedBox(height: 1),
                    Text(_tituloDestino,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: textoOscuro)),
                    Text(_subtituloDestino,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: grisTexto)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _finalizarRuta,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Finalizar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mapaWidget() {
    final ruta = _ruta;
    final mostrarTarjetas = !_navegando && !_llegada;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Container(
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: bordeCalido),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapa,
                options: MapOptions(
                  initialCenter: _destino,
                  initialZoom: 14,
                  onMapReady: () => _mapaListo = true,
                  interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'co.edu.uts.vive_santander_movil',
                  ),
                  if (ruta != null)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: ruta.puntos,
                          strokeWidth: 5,
                          color: tealClaro,
                          borderStrokeWidth: 2,
                          borderColor: Colors.white,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      if (_origen != null)
                        Marker(
                          point: _origen!,
                          width: 40,
                          height: 40,
                          child: Container(
                            decoration: BoxDecoration(
                              color: teal,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                            ),
                            child: Icon(_navegando ? Icons.navigation : Icons.my_location,
                                color: Colors.white, size: 17),
                          ),
                        ),
                      Marker(
                        point: _destino,
                        width: 42,
                        height: 42,
                        child: Container(
                          decoration: BoxDecoration(
                            color: _colorDestino,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                          ),
                          child: Icon(_iconoMarcador, color: Colors.white, size: 18),
                        ),
                      ),
                    ],
                  ),
                  ExpandableAttributionLayer(
                    initialExpansionDuration: Duration.zero,
                    expandedBuilder: (context) => const Text('© OpenStreetMap contributors · Rutas: OSRM'),
                  ),
                ],
              ),
              if (_cargando != null) Positioned.fill(child: _velo()),
              if (mostrarTarjetas) ...[
                if (ruta != null && _cargando == null)
                  Positioned(left: 10, right: 10, top: 10, child: _tarjetaRuta(ruta)),
                if (_errorRuta != null && _cargando == null)
                  Positioned(left: 10, right: 10, top: 10, child: _tarjetaError()),
                if (ruta == null && _errorRuta == null && _cargando == null)
                  Positioned(left: 10, right: 10, top: 10, child: _tarjetaAyuda()),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _velo() {
    return ColoredBox(
      color: Colors.black26,
      child: Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5)),
                const SizedBox(width: 12),
                Text(_cargando!, style: const TextStyle(fontWeight: FontWeight.w600, color: textoOscuro)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tarjetaRuta(Ruta ruta) {
    final yaCerca = ruta.distanciaMetros < 25;
    return _tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: durazno, borderRadius: BorderRadius.circular(11)),
                child: const Icon(Icons.route, size: 19, color: teal),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      yaCerca
                          ? _yaEnDestino
                          : '${distanciaRuta(ruta.distanciaMetros)} · ${duracionRuta(ruta.duracionSegundos)} en carro',
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: teal),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Desde: ${ruta.etiquetaOrigen}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: grisTexto),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!yaCerca) ...[
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _cargando == null ? _iniciarRuta : null,
              icon: const Icon(Icons.navigation, size: 18),
              label: const Text('Iniciar ruta'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _tarjetaError() {
    final puedeReintentar = _origen != null && _etiquetaOrigen != null;
    return _tarjeta(
      borde: rojo.withValues(alpha: .35),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: rojo, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(_errorRuta!, style: const TextStyle(fontSize: 12.5, height: 1.3, color: textoOscuro)),
            ),
          ),
          if (puedeReintentar) TextButton(onPressed: _reintentar, child: const Text('Reintentar')),
        ],
      ),
    );
  }

  Widget _tarjetaAyuda() {
    return _tarjeta(
      child: Row(
        children: [
          const Icon(Icons.directions, color: tealClaro, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Usa tu ubicación actual o busca una dirección para ver el recorrido hasta $_nombreDestino.',
              style: const TextStyle(fontSize: 12.5, color: grisTexto, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjeta({required Widget child, Color? borde}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borde ?? bordeCalido),
        boxShadow: const [BoxShadow(color: Color(0x26213038), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: child,
    );
  }
}
