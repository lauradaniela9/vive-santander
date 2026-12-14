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
    _iniciar();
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
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
            children: [
              const Text('HECHO PARA TI',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: azulClaro, letterSpacing: 1.4)),
              const SizedBox(height: 4),
              const Text('Tu próxima experiencia en Santander',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: azul, height: 1.15)),
              const SizedBox(height: 6),
              Text(
                'Ordenamos la agenda según tus intereses, la cercanía y la fecha. Sin historiales raros: reglas claras de categoría, distancia y tiempo.',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700, height: 1.4),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _usarUbicacion,
                icon: const Icon(Icons.my_location, size: 18),
                label: Text(_centro == null ? 'Usar mi ubicación' : 'Ubicación activa'),
              ),
              const SizedBox(height: 18),
              const Text('Tus intereses', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: azul)),
              const SizedBox(height: 2),
              Text('Toca para activar o desactivar; las recomendaciones se recalculan al instante.',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _categorias
                    .map((c) => FilterChip(
                          label: Text(c.nombre),
                          selected: _intereses.contains(c.slug),
                          selectedColor: colorHex(c.color).withValues(alpha: .18),
                          checkmarkColor: colorHex(c.color),
                          onSelected: (_) => _alternarInteres(c.slug),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 20),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(_error!, textAlign: TextAlign.center),
                )
              else if (_cargando)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_recomendaciones.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: Text('Aún no hay eventos próximos para recomendar.')),
                )
              else
                ..._recomendaciones.map((e) => EventoTarjeta(
                      evento: e,
                      motivos: true,
                      alTocar: () => Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => PantallaDetalle(eventoId: e.id)))
                          .then((_) => _cargar()),
                    )),
            ],
          ),
        ),
      ),
    );
  }
}
