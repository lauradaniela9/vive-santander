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
    backgroundColor: crema,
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
                    child: Text('Filtros',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: textoOscuro, letterSpacing: -0.3)),
                  ),
                  TextButton(
                    onPressed: _hayCambios ? _limpiar : null,
                    style: TextButton.styleFrom(
                      foregroundColor: teal,
                      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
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
                        _chip('Fecha', _orden == 'fecha', () => setState(() => _orden = 'fecha')),
                        _chip('Menor precio', _orden == 'precio', () => setState(() => _orden = 'precio')),
                        _chip('Más cercanos', _orden == 'distancia',
                            widget.hayUbicacion ? () => setState(() => _orden = 'distancia') : null),
                      ],
                    ),
                    if (!widget.hayUbicacion)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          'Para ordenar y filtrar por distancia, activa «Cerca de mí» en Explorar.',
                          style: TextStyle(fontSize: 12, color: grisTexto),
                        ),
                      ),
                    const SizedBox(height: 16),
                    _titulo('Municipio'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _chip('Todos', _municipio == null, () => setState(() => _municipio = null)),
                        ...widget.municipios.map(
                          (m) => _chip(
                            '${m.key} (${m.value})',
                            _municipio == m.key,
                            () => setState(() => _municipio = _municipio == m.key ? null : m.key),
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
                            .map((r) => _chip(
                                  r == null ? 'Sin límite' : '${r.round()} km',
                                  _radio == r,
                                  () => setState(() => _radio = r),
                                ))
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

  Widget _chip(String texto, bool seleccionado, VoidCallback? alTocar) {
    return ChoiceChip(
      label: Text(texto),
      selected: seleccionado,
      onSelected: alTocar == null ? null : (_) => alTocar(),
      showCheckmark: false,
      backgroundColor: Colors.white,
      selectedColor: teal,
      side: BorderSide(color: seleccionado ? teal : bordeCalido),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: seleccionado ? FontWeight.w700 : FontWeight.w600,
        color: seleccionado ? Colors.white : (alTocar == null ? grisSuave : textoOscuro),
      ),
    );
  }

  Widget _titulo(String texto) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(texto, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: teal, letterSpacing: .3)),
    );
  }
}
