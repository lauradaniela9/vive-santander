import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

const _apiUrlCompilada = String.fromEnvironment('API_URL');

String get baseUrl {
  if (_apiUrlCompilada.isNotEmpty) return _apiUrlCompilada;
  if (kIsWeb) return 'http://localhost:4000';
  if (defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:4000';
  return 'http://localhost:4000';
}

class ApiError implements Exception {
  final String mensaje;
  final int? estado;
  ApiError(this.mensaje, [this.estado]);
  @override
  String toString() => mensaje;
}

class Api {
  Api({required this.tokenActual});
  final String? Function() tokenActual;

  Uri uri(String ruta, [Map<String, String>? query]) =>
      Uri.parse('$baseUrl/api$ruta').replace(queryParameters: query);

  Future<dynamic> _pedir(
    String metodo,
    String ruta, {
    Map<String, String>? query,
    Object? cuerpo,
  }) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    final token = tokenActual();
    if (token != null) headers['Authorization'] = 'Bearer $token';
    late final http.Response respuesta;
    try {
      final request = http.Request(metodo, uri(ruta, query))..headers.addAll(headers);
      if (cuerpo != null) request.body = jsonEncode(cuerpo);
      respuesta = await http.Response.fromStream(await request.send())
          .timeout(const Duration(seconds: 90));
    } catch (_) {
      throw ApiError('No se pudo conectar con el servidor. Revisa tu conexión.');
    }
    final texto = utf8.decode(respuesta.bodyBytes);
    dynamic datos;
    try {
      datos = texto.isEmpty ? <String, dynamic>{} : jsonDecode(texto);
    } catch (_) {
      datos = <String, dynamic>{};
    }
    if (respuesta.statusCode >= 400) {
      final mensaje = datos is Map && datos['error'] is String
          ? datos['error'] as String
          : 'Ocurrió un error (${respuesta.statusCode}).';
      throw ApiError(mensaje, respuesta.statusCode);
    }
    return datos;
  }

  Future<Map<String, dynamic>> get(String ruta, [Map<String, String>? query]) async =>
      Map<String, dynamic>.from(await _pedir('GET', ruta, query: query));

  Future<Map<String, dynamic>> post(String ruta, Object cuerpo) async =>
      Map<String, dynamic>.from(await _pedir('POST', ruta, cuerpo: cuerpo));

  Future<Map<String, dynamic>> put(String ruta, Object cuerpo) async =>
      Map<String, dynamic>.from(await _pedir('PUT', ruta, cuerpo: cuerpo));

  Future<void> delete(String ruta) async => _pedir('DELETE', ruta);
}

class Evento {
  final int id;
  final String titulo;
  final String descripcion;
  final String municipio;
  final String lugar;
  final String direccion;
  final double lat;
  final double lng;
  final DateTime inicio;
  final DateTime? fin;
  final int aforo;
  final double precio;
  final String? imagenUrl;
  final String categoria;
  final String categoriaNombre;
  final String categoriaColor;
  final int reservados;
  final int cuposDisponibles;
  final double? distanciaKm;
  final double? score;
  final List<String> motivos;

  const Evento({
    required this.id,
    required this.titulo,
    required this.descripcion,
    required this.municipio,
    required this.lugar,
    required this.direccion,
    required this.lat,
    required this.lng,
    required this.inicio,
    required this.fin,
    required this.aforo,
    required this.precio,
    required this.imagenUrl,
    required this.categoria,
    required this.categoriaNombre,
    required this.categoriaColor,
    required this.reservados,
    required this.cuposDisponibles,
    required this.distanciaKm,
    required this.score,
    required this.motivos,
  });

  factory Evento.desdeJson(Map<String, dynamic> j) => Evento(
        id: j['id'] as int,
        titulo: j['titulo'] as String,
        descripcion: (j['descripcion'] ?? '') as String,
        municipio: j['municipio'] as String,
        lugar: j['lugar'] as String,
        direccion: (j['direccion'] ?? '') as String,
        lat: (j['lat'] as num).toDouble(),
        lng: (j['lng'] as num).toDouble(),
        inicio: DateTime.parse(j['inicio'] as String).toLocal(),
        fin: j['fin'] == null ? null : DateTime.parse(j['fin'] as String).toLocal(),
        aforo: (j['aforo'] as num).toInt(),
        precio: (j['precio'] as num).toDouble(),
        imagenUrl: j['imagen_url'] as String?,
        categoria: j['categoria'] as String,
        categoriaNombre: (j['categoria_nombre'] ?? '') as String,
        categoriaColor: (j['categoria_color'] ?? '#123B5D') as String,
        reservados: (j['reservados'] ?? 0) as int,
        cuposDisponibles: (j['cupos_disponibles'] ?? 0) as int,
        distanciaKm: (j['distancia_km'] as num?)?.toDouble(),
        score: (j['score'] as num?)?.toDouble(),
        motivos: (j['motivos'] as List?)?.cast<String>() ?? const [],
      );
}

class Categoria {
  final String slug;
  final String nombre;
  final String color;
  final int eventos;
  const Categoria(this.slug, this.nombre, this.color, this.eventos);
  factory Categoria.desdeJson(Map<String, dynamic> j) => Categoria(
        j['slug'] as String,
        j['nombre'] as String,
        (j['color'] ?? '#123B5D') as String,
        (j['eventos'] ?? 0) as int,
      );
}

class Reserva {
  final int id;
  final String codigo;
  final int cantidad;
  final String estado;
  final Evento? evento;

  const Reserva({
    required this.id,
    required this.codigo,
    required this.cantidad,
    required this.estado,
    required this.evento,
  });

  factory Reserva.desdeJson(Map<String, dynamic> j) => Reserva(
        id: j['id'] as int,
        codigo: j['codigo'] as String,
        cantidad: j['cantidad'] as int,
        estado: j['estado'] as String,
        evento: null,
      );

  factory Reserva.conEvento(Map<String, dynamic> j) {
    final e = Map<String, dynamic>.from(j['evento'] as Map);
    return Reserva(
      id: j['id'] as int,
      codigo: j['codigo'] as String,
      cantidad: j['cantidad'] as int,
      estado: j['estado'] as String,
      evento: Evento.desdeJson({
        'id': e['id'],
        'titulo': e['titulo'],
        'descripcion': '',
        'municipio': e['municipio'] ?? '',
        'lugar': e['lugar'] ?? '',
        'direccion': e['direccion'] ?? '',
        'lat': 0,
        'lng': 0,
        'inicio': e['inicio'],
        'fin': e['fin'],
        'aforo': 0,
        'precio': e['precio'] ?? 0,
        'imagen_url': null,
        'categoria': e['categoria'] ?? '',
        'categoria_nombre': e['categoria_nombre'] ?? '',
        'categoria_color': e['categoria_color'] ?? '#123B5D',
        'reservados': 0,
        'cupos_disponibles': 0,
      }),
    );
  }
}

class Usuario {
  final int id;
  final String nombre;
  final String email;
  final String rol;
  final String? municipio;
  final List<String> preferencias;

  const Usuario({
    required this.id,
    required this.nombre,
    required this.email,
    required this.rol,
    required this.municipio,
    required this.preferencias,
  });

  factory Usuario.desdeJson(Map<String, dynamic> j) => Usuario(
        id: j['id'] as int,
        nombre: j['nombre'] as String,
        email: j['email'] as String,
        rol: (j['rol'] ?? 'visitante') as String,
        municipio: j['municipio'] as String?,
        preferencias: (j['preferencias'] as List?)?.cast<String>() ?? const [],
      );

  bool get esOrganizador => rol == 'organizador';
}

class LugarTuristico {
  final int id;
  final String nombre;
  final String descripcion;
  final String municipio;
  final String tematica;
  final double lat;
  final double lng;
  final String? imagenUrl;
  final String direccion;
  final String fuente;
  final String fuenteUrl;
  final bool activo;
  final double? distanciaKm;

  const LugarTuristico({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.municipio,
    required this.tematica,
    required this.lat,
    required this.lng,
    required this.imagenUrl,
    required this.direccion,
    required this.fuente,
    required this.fuenteUrl,
    required this.activo,
    required this.distanciaKm,
  });

  factory LugarTuristico.desdeJson(Map<String, dynamic> j) => LugarTuristico(
        id: (j['id'] as num).toInt(),
        nombre: j['nombre'] as String,
        descripcion: (j['descripcion'] ?? '') as String,
        municipio: (j['municipio'] ?? '') as String,
        tematica: (j['tematica'] ?? 'naturaleza') as String,
        lat: (j['lat'] as num).toDouble(),
        lng: (j['lng'] as num).toDouble(),
        imagenUrl: j['imagen_url'] as String?,
        direccion: (j['direccion'] ?? '') as String,
        fuente: (j['fuente'] ?? '') as String,
        fuenteUrl: (j['fuente_url'] ?? '') as String,
        activo: (j['activo'] ?? true) as bool,
        distanciaKm: (j['distancia_km'] as num?)?.toDouble(),
      );
}
