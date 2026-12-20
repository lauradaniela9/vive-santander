import 'package:flutter/material.dart';

import '../pantallas/entrar.dart';
import '../sesion.dart';

class BotonFavorito extends StatefulWidget {
  const BotonFavorito({super.key, required this.eventoId});

  final int eventoId;

  @override
  State<BotonFavorito> createState() => _BotonFavoritoState();
}

class _BotonFavoritoState extends State<BotonFavorito> {
  bool _ocupado = false;

  Future<void> _alternar() async {
    if (_ocupado) return;
    final sesion = Sesion.instancia;
    if (!sesion.autenticado) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PantallaEntrar()));
      if (!mounted || !sesion.autenticado) return;
    }
    setState(() => _ocupado = true);
    try {
      final guardado = await sesion.alternarFavorito(widget.eventoId);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(guardado ? 'Evento guardado en Guardados.' : 'Evento quitado de Guardados.'),
          duration: const Duration(seconds: 2),
        ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sesion = Sesion.instancia;
    return AnimatedBuilder(
      animation: sesion,
      builder: (context, _) {
        final guardado = sesion.autenticado && sesion.esFavorito(widget.eventoId);
        return IconButton(
          tooltip: guardado ? 'Quitar de Guardados' : 'Guardar evento',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          iconSize: 22,
          onPressed: _ocupado ? null : _alternar,
          icon: _ocupado
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Icon(
                  guardado ? Icons.favorite : Icons.favorite_border,
                  color: guardado ? const Color(0xFFD64545) : Colors.grey.shade600,
                ),
        );
      },
    );
  }
}
