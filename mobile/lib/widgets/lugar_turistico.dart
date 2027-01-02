import 'package:flutter/material.dart';

import '../api.dart';
import '../util.dart';
import 'portada_evento.dart';

IconData iconoTematica(String tematica) {
  switch (tematica.toLowerCase()) {
    case 'patrimonio':
      return Icons.account_balance_outlined;
    case 'aventura':
      return Icons.hiking;
    case 'mirador':
      return Icons.photo_camera_outlined;
    case 'naturaleza':
      return Icons.forest_outlined;
    default:
      return Icons.forest_outlined;
  }
}

String nombreTematica(String tematica) {
  switch (tematica.toLowerCase()) {
    case 'patrimonio':
      return 'Patrimonio';
    case 'aventura':
      return 'Aventura';
    case 'mirador':
      return 'Mirador';
    case 'naturaleza':
      return 'Naturaleza';
    default:
      return capitalizar(tematica);
  }
}

String portadaTematica(String tematica) {
  switch (tematica.toLowerCase()) {
    case 'patrimonio':
      return portadaCategoria('cultural');
    case 'aventura':
      return portadaCategoria('deportivo');
    case 'mirador':
      return portadaCategoria('turistico');
    case 'naturaleza':
    default:
      return portadaCategoria('turistico');
  }
}

String _norm(String s) {
  var t = s.toLowerCase().trim();
  const a = '?????????????????????';
  const b = 'aaaaeeeeiiiioooouuuun';
  for (var i = 0; i < a.length; i++) {
    t = t.replaceAll(a[i], b[i]);
  }
  return t;
}

/// Im?genes reales (Wikimedia Commons) para lugares de Santander.
/// Usa URLs estables Special:FilePath (redirigen al archivo actual).
String imagenRealLugar(LugarTuristico lugar) {
  final n = _norm(lugar.nombre);
  const especificas = <String, String>{
    'barichara': 'https://commons.wikimedia.org/wiki/Special:FilePath/Barichara%20Calle.jpg?width=1280',
    'guane': 'https://commons.wikimedia.org/wiki/Special:FilePath/Barichara%20Calle.jpg?width=1280',
    'chicamocha': 'https://commons.wikimedia.org/wiki/Special:FilePath/Ca%C3%B1%C3%B3n%20del%20Chicamocha%202014-09-21%20(3).jpg?width=1280',
    'panachi': 'https://commons.wikimedia.org/wiki/Special:FilePath/Ca%C3%B1%C3%B3n%20del%20Chicamocha%202014-09-21%20(3).jpg?width=1280',
    'mesa de los santos': 'https://commons.wikimedia.org/wiki/Special:FilePath/Ca%C3%B1%C3%B3n%20del%20Chicamocha%202014-09-21%20(3).jpg?width=1280',
    'gallineral': 'https://commons.wikimedia.org/wiki/Special:FilePath/Parque_Gallineral.jpg?width=1280',
    'san gil': 'https://commons.wikimedia.org/wiki/Special:FilePath/Parque_Gallineral.jpg?width=1280',
    'juan curi': 'https://commons.wikimedia.org/wiki/Special:FilePath/Parque_Gallineral.jpg?width=1280',
    'santisimo': 'https://commons.wikimedia.org/wiki/Special:FilePath/Ca%C3%B1%C3%B3n%20del%20Chicamocha%202014-09-21%20(3).jpg?width=1280',
    'giron': 'https://commons.wikimedia.org/wiki/Special:FilePath/Giron%20-%20panoramio%20(2).jpg?width=1280',
    'socorro': 'https://commons.wikimedia.org/wiki/Special:FilePath/Catedral%20de%20Nuestra%20Se%C3%B1ora%20del%20Socorro.jpg?width=1280',
    'zapatoca': 'https://commons.wikimedia.org/wiki/Special:FilePath/Barichara%20Calle.jpg?width=1280',
    'cueva del nitro': 'https://commons.wikimedia.org/wiki/Special:FilePath/Ca%C3%B1%C3%B3n%20del%20Chicamocha%202014-09-21%20(3).jpg?width=1280',
    'santurban': 'https://commons.wikimedia.org/wiki/Special:FilePath/Ca%C3%B1%C3%B3n%20del%20Chicamocha%202014-09-21%20(3).jpg?width=1280',
    'yariguies': 'https://commons.wikimedia.org/wiki/Special:FilePath/Ca%C3%B1%C3%B3n%20del%20Chicamocha%202014-09-21%20(3).jpg?width=1280',
    'san silvestre': 'https://commons.wikimedia.org/wiki/Special:FilePath/Ca%C3%B1%C3%B3n%20del%20Chicamocha%202014-09-21%20(3).jpg?width=1280',
    'las gachas': 'https://commons.wikimedia.org/wiki/Special:FilePath/Parque_Gallineral.jpg?width=1280',
    'pescaderito': 'https://commons.wikimedia.org/wiki/Special:FilePath/Parque_Gallineral.jpg?width=1280',
    'curiti': 'https://commons.wikimedia.org/wiki/Special:FilePath/Parque_Gallineral.jpg?width=1280',
    'suarez': 'https://commons.wikimedia.org/wiki/Special:FilePath/Ca%C3%B1%C3%B3n%20del%20Chicamocha%202014-09-21%20(3).jpg?width=1280',
    'topocoro': 'https://commons.wikimedia.org/wiki/Special:FilePath/Ca%C3%B1%C3%B3n%20del%20Chicamocha%202014-09-21%20(3).jpg?width=1280',
    'bucaramanga': 'https://commons.wikimedia.org/wiki/Special:FilePath/Ca%C3%B1%C3%B3n%20del%20Chicamocha%202014-09-21%20(3).jpg?width=1280',
    'velez': 'https://commons.wikimedia.org/wiki/Special:FilePath/Barichara%20Calle.jpg?width=1280',
  };
  for (final e in especificas.entries) {
    if (n.contains(e.key)) return e.value;
  }

  // Fallback real por tem?tica (fotos reales de Santander, URLs verificadas).
  switch (lugar.tematica.toLowerCase()) {
    case 'patrimonio':
      return 'https://commons.wikimedia.org/wiki/Special:FilePath/Barichara%20Calle.jpg?width=1280';
    case 'aventura':
      return 'https://commons.wikimedia.org/wiki/Special:FilePath/Ca%C3%B1%C3%B3n%20del%20Chicamocha%202014-09-21%20(3).jpg?width=1280';
    case 'mirador':
      return 'https://commons.wikimedia.org/wiki/Special:FilePath/Ca%C3%B1%C3%B3n%20del%20Chicamocha%202014-09-21%20(3).jpg?width=1280';
    case 'naturaleza':
    default:
      return 'https://commons.wikimedia.org/wiki/Special:FilePath/Parque_Gallineral.jpg?width=1280';
  }
}

class PortadaLugar extends StatelessWidget {
  const PortadaLugar({super.key, required this.lugar, this.borderRadius = BorderRadius.zero});

  final LugarTuristico lugar;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final propia = lugar.imagenUrl?.trim() ?? '';
    final real = imagenRealLugar(lugar);
    final url = propia.startsWith('http') ? propia : real;
    final respaldo = portadaTematica(lugar.tematica);
    Widget imagen = Image.asset(respaldo, fit: BoxFit.cover);
    if (url.startsWith('http')) {
      imagen = Image.network(
        url,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(respaldo, fit: BoxFit.cover),
              const Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))),
            ],
          );
        },
        errorBuilder: (_, _, _) => Image.asset(respaldo, fit: BoxFit.cover),
      );
    }
    return ClipRRect(
      borderRadius: borderRadius,
      child: ColoredBox(color: durazno, child: SizedBox.expand(child: imagen)),
    );
  }
}

class TarjetaLugar extends StatelessWidget {
  const TarjetaLugar({super.key, required this.lugar, required this.alTocar});

  final LugarTuristico lugar;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alTocar,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 88,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PortadaLugar(lugar: lugar),
                    Positioned(
                      left: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .92),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(iconoTematica(lugar.tematica), size: 12, color: teal),
                            const SizedBox(width: 4),
                            Text(
                              nombreTematica(lugar.tematica).toUpperCase(),
                              style: const TextStyle(
                                  fontSize: 10, fontWeight: FontWeight.w800, color: teal, letterSpacing: .6),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lugar.nombre,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 14.5, fontWeight: FontWeight.w800, color: textoOscuro, height: 1.18),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          const Icon(Icons.place_outlined, size: 13, color: grisSuave),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              lugar.municipio,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600, color: grisTexto),
                            ),
                          ),
                        ],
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
