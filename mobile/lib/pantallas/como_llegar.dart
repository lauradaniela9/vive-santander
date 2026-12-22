import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../api.dart';
import '../rutas.dart';
import '../util.dart';

class PantallaComoLlegar extends StatefulWidget {
  const PantallaComoLlegar({super.key, required this.evento});

  final Evento evento;

  @override
  State<PantallaComoLlegar> createState() => _PantallaComoLlegarState();
}

class _PantallaComoLlegarState extends State<PantallaComoLlegar> {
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
  int _solicitud = 0;
  int _busqueda = 0;

  Evento get _evento => widget.evento;
  LatLng get _destino => LatLng(_evento.lat, _evento.lng);

  @override
  void dispose() {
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
    try {
      final servicioActivo = await Geolocator.isLocationServiceEnabled();
      if (!mounted || solicitud != _solicitud) return;
      if (!servicioActivo) {
        _detener('Activa la ubicación (GPS) de tu celular e inténtalo de nuevo.');
        return;
      }
      var permiso = await Geolocator.checkPermission();
      if (!mounted || solicitud != _solicitud) return;
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
        if (!mounted || solicitud != _solicitud) return;
      }
      if (permiso == LocationPermission.denied || permiso == LocationPermission.deniedForever) {
        _detener('Permiso de ubicación denegado. Actívalo en los ajustes del celular o escribe una dirección.');
        return;
      }
      final posicion = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 25)),
      );
      if (!mounted || solicitud != _solicitud) return;
      await _trazar(LatLng(posicion.latitude, posicion.longitude), 'Tu ubicación actual');
    } catch (_) {
      if (!mounted || solicitud != _solicitud) return;
      _detener('No se pudo obtener tu ubicación. Revisa que el GPS esté activo o escribe una dirección.');
    }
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
      final ruta = await calcularRuta(origen: origen, destino: _destino, etiquetaOrigen: etiqueta);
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

  void _reintentar() {
    final origen = _origen;
    final etiqueta = _etiquetaOrigen;
    if (origen == null || etiqueta == null) return;
    _trazar(origen, etiqueta);
  }

  void _encuadrar(List<LatLng> puntos) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _mapa.fitCamera(CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(puntos),
        padding: const EdgeInsets.all(48),
        maxZoom: 15.5,
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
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
                  const Expanded(
                    child: Text(
                      'Cómo llegar',
                      style: TextStyle(
                          fontSize: 28, fontWeight: FontWeight.w800, color: textoOscuro, letterSpacing: -0.5),
                    ),
                  ),
                ],
              ),
            ),
            _panel(),
            Expanded(child: _mapaWidget()),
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
                  child: const Icon(Icons.event_outlined, size: 19, color: teal),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_evento.lugar,
                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: textoOscuro)),
                      const SizedBox(height: 1),
                      Text('${_evento.direccion} · ${_evento.municipio}',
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

  Widget _mapaWidget() {
    final ruta = _ruta;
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
                            child: const Icon(Icons.my_location, color: Colors.white, size: 17),
                          ),
                        ),
                      Marker(
                        point: _destino,
                        width: 42,
                        height: 42,
                        child: Container(
                          decoration: BoxDecoration(
                            color: colorHex(_evento.categoriaColor),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                          ),
                          child: const Icon(Icons.event, color: Colors.white, size: 18),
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
              if (ruta != null && _cargando == null)
                Positioned(left: 10, right: 10, top: 10, child: _tarjetaRuta(ruta)),
              if (_errorRuta != null && _cargando == null)
                Positioned(left: 10, right: 10, top: 10, child: _tarjetaError()),
              if (ruta == null && _errorRuta == null && _cargando == null)
                Positioned(left: 10, right: 10, top: 10, child: _tarjetaAyuda()),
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
      child: Row(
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
                      ? 'Ya estás en el lugar del evento'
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
              'Usa tu ubicación actual o busca una dirección para ver el recorrido hasta el evento.',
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
