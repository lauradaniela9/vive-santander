import 'package:flutter/material.dart';

const azul = Color(0xFF123B5D);
const azulClaro = Color(0xFF2E6C93);
const acento = Color(0xFFF7B733);
const arena = Color(0xFFF5F1E8);
const verde = Color(0xFF1E7B4D);
const rojo = Color(0xFFB3261E);

const _dias = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];
const _meses = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];
const _mesesCortos = ['ENE', 'FEB', 'MAR', 'ABR', 'MAY', 'JUN', 'JUL', 'AGO', 'SEP', 'OCT', 'NOV', 'DIC'];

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

String fechaCorta(DateTime fecha) => '${fecha.day} ${_mesesCortos[fecha.month - 1]}';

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
  return valor == null ? azul : Color(valor);
}
