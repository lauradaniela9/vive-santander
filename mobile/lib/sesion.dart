import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';

class Sesion extends ChangeNotifier {
  Sesion._();
  static final Sesion instancia = Sesion._();

  String? _token;
  Usuario? usuario;
  bool cargando = true;
  final Set<int> _favoritos = <int>{};

  String? get token => _token;
  bool get autenticado => usuario != null;
  bool get esOrganizador => usuario?.esOrganizador ?? false;
  bool esFavorito(int eventoId) => _favoritos.contains(eventoId);
  int get totalFavoritos => _favoritos.length;

  late final Api api = Api(tokenActual: () => _token);

  Future<void> iniciar() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('vive_santander_token');
    if (_token != null) {
      try {
        final datos = await api.get('/auth/perfil');
        final persona = Usuario.desdeJson(Map<String, dynamic>.from(datos['usuario'] as Map));
        if (persona.esOrganizador) {
          _token = null;
          await prefs.remove('vive_santander_token');
        } else {
          usuario = persona;
          await cargarFavoritos();
        }
      } catch (_) {
        _token = null;
        usuario = null;
        _favoritos.clear();
        await prefs.remove('vive_santander_token');
      }
    }
    cargando = false;
    notifyListeners();
  }

  Future<void> cargarFavoritos() async {
    if (!autenticado) {
      _favoritos.clear();
      return;
    }
    try {
      final datos = await api.get('/favoritos');
      final lista = (datos['favoritos'] as List?) ?? const [];
      _favoritos
        ..clear()
        ..addAll(lista.whereType<Map>().map((e) => (e['id'] as num).toInt()));
    } catch (_) {
      // Sin conexión se conserva lo que ya estaba marcado en esta sesión.
    }
    notifyListeners();
  }

  Future<bool> alternarFavorito(int eventoId) async {
    if (_favoritos.contains(eventoId)) {
      await api.delete('/favoritos/$eventoId');
      _favoritos.remove(eventoId);
    } else {
      await api.post('/favoritos/$eventoId', const <String, dynamic>{});
      _favoritos.add(eventoId);
    }
    notifyListeners();
    return _favoritos.contains(eventoId);
  }

  Future<void> entrar(String email, String password, {bool recordar = true}) async {
    final datos = await api.post('/auth/login', {'email': email, 'password': password});
    final persona = Usuario.desdeJson(Map<String, dynamic>.from(datos['usuario'] as Map));
    if (persona.esOrganizador) {
      throw ApiError(
        'Esta aplicación es para visitantes. Los organizadores gestionan sus eventos en la versión web.',
      );
    }
    await _guardar(datos, recordar: recordar);
  }

  Future<void> entrarConGoogle({
    required String idToken,
    bool recordar = true,
    bool aceptaPrivacidad = false,
    bool mayorEdad = false,
  }) async {
    final datos = await api.post('/auth/google', {
      'idToken': idToken,
      'acepta_privacidad': aceptaPrivacidad,
      'mayor_edad': mayorEdad,
    });
    final persona = Usuario.desdeJson(Map<String, dynamic>.from(datos['usuario'] as Map));
    if (persona.esOrganizador) {
      throw ApiError(
        'Esta aplicación es para visitantes. Los organizadores gestionan sus eventos en la versión web.',
      );
    }
    await _guardar(datos, recordar: recordar);
  }

  Future<void> registrar(Map<String, dynamic> datosUsuario) async {
    final datos = await api.post('/auth/registro', {...datosUsuario, 'rol': 'visitante'});
    await _guardar(datos);
  }

  Future<void> _guardar(Map<String, dynamic> datos, {bool recordar = true}) async {
    _token = datos['token'] as String;
    usuario = Usuario.desdeJson(Map<String, dynamic>.from(datos['usuario'] as Map));
    final prefs = await SharedPreferences.getInstance();
    if (recordar) {
      await prefs.setString('vive_santander_token', _token!);
    } else {
      await prefs.remove('vive_santander_token');
    }
    await cargarFavoritos();
    notifyListeners();
  }

  Future<void> actualizarPerfil(Map<String, dynamic> cambios) async {
    final datos = await api.put('/auth/perfil', cambios);
    usuario = Usuario.desdeJson(Map<String, dynamic>.from(datos['usuario'] as Map));
    notifyListeners();
  }

  Future<void> eliminarCuenta() async {
    await api.delete('/auth/perfil');
    await salir();
  }

  Future<void> salir() async {
    _token = null;
    usuario = null;
    _favoritos.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('vive_santander_token');
    notifyListeners();
  }
}
