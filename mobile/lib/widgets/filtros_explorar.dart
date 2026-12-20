import 'package:flutter/material.dart';

import '../util.dart';

class FiltrosExplorar {
  const FiltrosExplorar({this.orden = 'fecha', this.municipio, this.radioKm});

  final String orden;
  final String? municipio;
  final double? radioKm;

  bool get hayCambios => orden != 'fecha' || municipio != null || radioKm != null;
}

const _radios = <double?>[null, 5, 10, 20, 50];

Future<FiltrosExplorar?> abrirHojaFiltros(
  BuildContext context, {
  required FiltrosExplorar actuales,
  required List<MapEntry<String, int>> municipios,
  required bool hayUbicacion,
}) {
  return showModalBottomSheet<FiltrosExplorar>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: const Color(0xFFF8F6F1),
    builder: (_) => _HojaFiltros(actuales: actuales, municipios: municipios, hayUbicacion: hayUbicacion),
  );
}

class _HojaFiltros extends StatefulWidget {
  const _HojaFiltros({required this.actuales, required this.municipios, required this.hayUbicacion});

  final FiltrosExplorar actuales;
  final List<MapEntry<String, int>> municipios;
  final bool hayUbicacion;

  @override
  State<_HojaFiltros> createState() => _HojaFiltrosState();
}

class _HojaFiltrosState extends State<_HojaFiltros> {
  late String _orden = widget.actuales.orden;
  late String? _municipio = widget.actuales.municipio;
  late double? _radio = widget.actuales.radioKm;

  bool get _hayCambios => _orden != 'fecha' || _municipio != null || _radio != null;

  void _limpiar() {
    setState(() {
      _orden = 'fecha';
      _municipio = null;
      _radio = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final maxAlto = MediaQuery.of(context).size.height * 0.85;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxAlto),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 12, 4),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Filtros', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: azul)),
                  ),
                  TextButton(
                    onPressed: _hayCambios ? _limpiar : null,
                    child: const Text('Limpiar'),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _titulo('Ordenar por'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Fecha'),
                          selected: _orden == 'fecha',
                          onSelected: (_) => setState(() => _orden = 'fecha'),
                        ),
                        ChoiceChip(
                          label: const Text('Menor precio'),
                          selected: _orden == 'precio',
                          onSelected: (_) => setState(() => _orden = 'precio'),
                        ),
                        ChoiceChip(
                          label: const Text('Más cercanos'),
                          selected: _orden == 'distancia',
                          onSelected: widget.hayUbicacion ? (_) => setState(() => _orden = 'distancia') : null,
                        ),
                      ],
                    ),
                    if (!widget.hayUbicacion)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Para ordenar y filtrar por distancia, activa «Cerca de mí» en Explorar.',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                        ),
                      ),
                    const SizedBox(height: 16),
                    _titulo('Municipio'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Todos'),
                          selected: _municipio == null,
                          onSelected: (_) => setState(() => _municipio = null),
                        ),
                        ...widget.municipios.map(
                          (m) => ChoiceChip(
                            label: Text('${m.key} (${m.value})'),
                            selected: _municipio == m.key,
                            onSelected: (_) => setState(() => _municipio = _municipio == m.key ? null : m.key),
                          ),
                        ),
                      ],
                    ),
                    if (widget.hayUbicacion) ...[
                      const SizedBox(height: 16),
                      _titulo('Radio de cercanía'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _radios
                            .map(
                              (r) => ChoiceChip(
                                label: Text(r == null ? 'Sin límite' : '${r.round()} km'),
                                selected: _radio == r,
                                onSelected: (_) => setState(() => _radio = r),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(
                    FiltrosExplorar(
                      orden: _orden,
                      municipio: _municipio,
                      radioKm: widget.hayUbicacion ? _radio : null,
                    ),
                  ),
                  child: const Text('Aplicar filtros'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _titulo(String texto) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(texto, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: azul, letterSpacing: .3)),
    );
  }
}
