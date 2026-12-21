import 'package:flutter/material.dart';

const teal = Color(0xFF0F5258);
const tealClaro = Color(0xFF2B7A80);
const terracota = Color(0xFFC83F11);
const crema = Color(0xFFFFF6ED);
const durazno = Color(0xFFFCE3CF);
const textoOscuro = Color(0xFF213038);
const bordeCalido = Color(0xFFEEDCCB);
const grisSuave = Color(0xFF7A8A8F);
const grisTexto = Color(0xFF5B6B70);

// Nombres anteriores que siguen usando las pantallas aún no rediseñadas.
const azul = teal;
const azulClaro = tealClaro;
const acento = terracota;
const arena = Color(0xFFFBEBDD);
const verde = Color(0xFF1E7B4D);
const rojo = Color(0xFFB3261E);

const _dias = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];
const _diasCortos = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
const _meses = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];
const _mesesCortos = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
const _mesesMayus = ['ENE', 'FEB', 'MAR', 'ABR', 'MAY', 'JUN', 'JUL', 'AGO', 'SEP', 'OCT', 'NOV', 'DIC'];

String capitalizar(String texto) =>
    texto.isEmpty ? texto : texto[0].toUpperCase() + texto.substring(1);

String hora12(DateTime fecha) {
  final h = fecha.hour % 12 == 0 ? 12 : fecha.hour % 12;
  final m = fecha.minute.toString().padLeft(2, '0');
  final sufijo = fecha.hour < 12 ? 'a. m.' : 'p. m.';
  return '$h:$m $sufijo';
}

String fechaLarga(DateTime fecha) =>
    '${capitalizar(_dias[fecha.weekday - 1])}, ${fecha.day} de ${_meses[fecha.month - 1]} · ${hora12(fecha)}';

String fechaDia(DateTime fecha) =>
    '${capitalizar(_dias[fecha.weekday - 1])}, ${fecha.day} de ${_meses[fecha.month - 1]}';

String mesYAnio(DateTime fecha) => '${capitalizar(_meses[fecha.month - 1])} ${fecha.year}';

String fechaCorta(DateTime fecha) => '${fecha.day} ${_mesesMayus[fecha.month - 1]}';

String fechaCortaHora(DateTime fecha) =>
    '${capitalizar(_diasCortos[fecha.weekday - 1])} ${fecha.day} ${_mesesCortos[fecha.month - 1]} · ${hora12(fecha)}';

String precioCOP(double precio) {
  if (precio <= 0) return 'Gratis';
  final entero = precio.round().toString();
  final conPuntos = entero.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]}.',
  );
  return '\$ $conPuntos';
}

String distanciaTexto(double? km) {
  if (km == null) return '';
  if (km < 1) return 'A ${(km * 1000).round()} m de ti';
  return 'A ${km.toStringAsFixed(1)} km de ti';
}

String distanciaRuta(double metros) {
  if (metros < 1000) return '${metros.round()} m';
  return '${(metros / 1000).toStringAsFixed(1)} km';
}

String duracionRuta(double segundos) {
  final minutos = (segundos / 60).ceil();
  if (minutos < 60) return '$minutos min';
  final horas = minutos ~/ 60;
  final resto = minutos % 60;
  return resto == 0 ? '$horas h' : '$horas h $resto min';
}

Color colorHex(String hex) {
  var limpio = hex.replaceAll('#', '');
  if (limpio.length == 6) limpio = 'FF$limpio';
  final valor = int.tryParse(limpio, radix: 16);
  return valor == null ? teal : Color(valor);
}
