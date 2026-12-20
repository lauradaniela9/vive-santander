import 'package:flutter/material.dart';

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
          style: FilledButton.styleFrom(backgroundColor: rojo),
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
        if (!sesion.autenticado) {
          return Scaffold(
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 74,
                        height: 74,
                        decoration: const BoxDecoration(color: azul, shape: BoxShape.circle),
                        child: const Icon(Icons.person, color: Colors.white, size: 40),
                      ),
                      const SizedBox(height: 16),
                      const Text('Tu cuenta en Vive Santander',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: azul)),
                      const SizedBox(height: 6),
                      const Text(
                        'Crea una cuenta para reservar cupos y recibir recomendaciones de eventos en Santander. Si organizas eventos, usa la versión web.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey, height: 1.4),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: () =>
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PantallaEntrar())),
                        child: const Text('Ingresar o crear cuenta'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        final usuario = sesion.usuario!;
        return Scaffold(
          appBar: AppBar(title: const Text('Mi cuenta')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: azul,
                    child: Text(usuario.nombre.substring(0, 1).toUpperCase(),
                        style: const TextStyle(fontSize: 26, color: Colors.white, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(usuario.nombre, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: azul)),
                        Text(usuario.email, style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: arena, borderRadius: BorderRadius.circular(20)),
                          child: const Text('Visitante',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: azul)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (usuario.municipio != null && usuario.municipio!.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.place_outlined, color: azulClaro),
                  title: const Text('Municipio'),
                  subtitle: Text(usuario.municipio!),
                ),
              ListTile(
                leading: const Icon(Icons.interests_outlined, color: azulClaro),
                title: const Text('Intereses'),
                subtitle: Text(usuario.preferencias.isEmpty
                    ? 'Sin intereses marcados; configúralos en «Para ti».'
                    : usuario.preferencias.join(', ')),
              ),
              ListTile(
                leading: const Icon(Icons.favorite_border, color: azulClaro),
                title: const Text('Eventos guardados'),
                subtitle: Text(sesion.totalFavoritos == 0
                    ? 'Los eventos que marques con el corazón.'
                    : '${sesion.totalFavoritos} evento(s) guardado(s).'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PantallaGuardados()),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.delete_forever_outlined, color: rojo),
                title: const Text('Eliminar mi cuenta', style: TextStyle(color: rojo)),
                subtitle: const Text('Borra tu cuenta, tus reservas y tus datos personales.'),
                onTap: () => _confirmarEliminacion(context, sesion),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout, color: rojo),
                title: const Text('Cerrar sesión', style: TextStyle(color: rojo)),
                onTap: () async {
                  await sesion.salir();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sesión cerrada.')));
                  }
                },
              ),
              const SizedBox(height: 20),
              const Text(
                'Vive Santander · trabajo de grado UTS 65-2026-160\nDatos de demostración, no respuestas de la investigación.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
        );
      },
    );
  }
}
