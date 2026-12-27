import 'package:flutter/material.dart';

import '../api.dart';
import '../navegacion.dart';
import '../sesion.dart';
import '../util.dart';
import 'entrar.dart';
import 'guardados.dart';

Future<void> _confirmarEliminacion(BuildContext context, Sesion sesion) async {
  final confirmar = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('¿Eliminar tu cuenta?'),
      content: const Text(
        'Se borrarán tu cuenta, tus reservas y tus datos personales. Esta acción no se puede deshacer.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: rojo, minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Eliminar'),
        ),
      ],
    ),
  );
  if (confirmar != true) return;
  try {
    await sesion.eliminarCuenta();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cuenta y datos eliminados.')),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }
}

class PantallaCuenta extends StatelessWidget {
  const PantallaCuenta({super.key});

  @override
  Widget build(BuildContext context) {
    final sesion = Sesion.instancia;
    return AnimatedBuilder(
      animation: sesion,
      builder: (context, _) {
        if (!sesion.autenticado) return _invitacion(context);
        final usuario = sesion.usuario!;
        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                const Text(
                  'Mi cuenta',
                  style: TextStyle(
                      fontSize: 30, fontWeight: FontWeight.w800, color: textoOscuro, letterSpacing: -0.6),
                ),
                const SizedBox(height: 14),
                _perfil(usuario),
                const SizedBox(height: 14),
                _tarjeta([
                  if (usuario.municipio != null && usuario.municipio!.isNotEmpty)
                    _fila(
                      icono: Icons.place_outlined,
                      titulo: 'Municipio',
                      subtitulo: usuario.municipio!,
                    ),
                  _fila(
                    icono: Icons.interests_outlined,
                    titulo: 'Intereses y preferencias',
                    subtitulo: usuario.preferencias.isEmpty
                        ? 'Sin intereses marcados; elígelos en «Para ti».'
                        : usuario.preferencias.map(capitalizar).join(', '),
                    chevron: true,
                    alTocar: () => indiceTab.value = tabParaTi,
                  ),
                  _fila(
                    icono: Icons.favorite_border,
                    titulo: 'Eventos guardados',
                    subtitulo: sesion.totalFavoritos == 0
                        ? 'Los eventos que marques con el corazón.'
                        : '${sesion.totalFavoritos} evento(s) guardado(s).',
                    chevron: true,
                    alTocar: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PantallaGuardados()),
                    ),
                  ),
                ]),
                const SizedBox(height: 14),
                _tarjeta([
                  _fila(
                    icono: Icons.delete_forever_outlined,
                    titulo: 'Eliminar mi cuenta',
                    subtitulo: 'Borra tu cuenta, tus reservas y tus datos personales.',
                    color: rojo,
                    alTocar: () => _confirmarEliminacion(context, sesion),
                  ),
                  _fila(
                    icono: Icons.logout,
                    titulo: 'Cerrar sesión',
                    color: rojo,
                    alTocar: () async {
                      await sesion.salir();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sesión cerrada.')));
                      }
                    },
                  ),
                ]),
                const SizedBox(height: 18),
                const Text(
                  'GuaneGo · trabajo de grado UTS 65-2026-160\nDatos de demostración, no respuestas de la investigación.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: grisSuave, height: 1.5),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _perfil(Usuario usuario) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFBDCC4), durazno],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -12,
            top: -16,
            child: Icon(Icons.location_on_outlined, size: 96, color: Colors.white.withValues(alpha: .35)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: teal, shape: BoxShape.circle),
                  child: Text(
                    usuario.nombre.substring(0, 1).toUpperCase(),
                    style: const TextStyle(fontSize: 24, color: Colors.white, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        usuario.nombre,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w800, color: textoOscuro, height: 1.2),
                      ),
                      const SizedBox(height: 2),
                      Text(usuario.email, style: const TextStyle(fontSize: 13, color: grisTexto)),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                        child: const Text('Visitante',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: teal)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjeta(List<Widget> filas) {
    final hijos = <Widget>[];
    for (var i = 0; i < filas.length; i++) {
      if (i > 0) {
        hijos.add(const Divider(height: 1, thickness: 1, color: bordeCalido, indent: 64, endIndent: 16));
      }
      hijos.add(filas[i]);
    }
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(children: hijos),
    );
  }

  Widget _fila({
    required IconData icono,
    required String titulo,
    String? subtitulo,
    Color? color,
    VoidCallback? alTocar,
    bool chevron = false,
  }) {
    final peligro = color == rojo;
    final contenido = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: peligro ? rojo.withValues(alpha: .09) : durazno,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icono, size: 19, color: peligro ? rojo : teal),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo,
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: color ?? textoOscuro)),
                if (subtitulo != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitulo, style: const TextStyle(fontSize: 12.5, color: grisTexto, height: 1.35)),
                ],
              ],
            ),
          ),
          if (chevron)
            const Padding(
              padding: EdgeInsets.only(left: 8),
              child: Icon(Icons.chevron_right, size: 20, color: grisSuave),
            ),
        ],
      ),
    );
    if (alTocar == null) return contenido;
    return InkWell(onTap: alTocar, child: contenido);
  }

  Widget _beneficio(IconData icono, String texto) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(color: durazno, borderRadius: BorderRadius.circular(10)),
          child: Icon(icono, size: 17, color: teal),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(texto,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: textoOscuro)),
        ),
      ],
    );
  }

  Widget _invitacion(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Text(
                'Mi cuenta',
                style: TextStyle(
                    fontSize: 30, fontWeight: FontWeight.w800, color: textoOscuro, letterSpacing: -0.6),
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(color: durazno, borderRadius: BorderRadius.circular(20)),
                            child: const Icon(Icons.person_outline, size: 34, color: teal),
                          ),
                          const SizedBox(height: 16),
                          const Text('Tu cuenta en GuaneGo',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: textoOscuro)),
                          const SizedBox(height: 8),
                          const Text(
                            'Crea una cuenta para reservar cupos y recibir recomendaciones de eventos en Santander. Si organizas eventos, usa la versión web.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13.5, color: grisTexto, height: 1.45),
                          ),
                          const SizedBox(height: 18),
                          _beneficio(Icons.confirmation_number_outlined, 'Reserva tu cupo en segundos'),
                          const SizedBox(height: 8),
                          _beneficio(Icons.favorite_border, 'Guarda tus eventos favoritos'),
                          const SizedBox(height: 8),
                          _beneficio(Icons.auto_awesome_outlined, 'Recomendaciones según tus intereses'),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: () => Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => const PantallaEntrar())),
                              child: const Text('Ingresar o crear cuenta'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
