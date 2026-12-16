import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';

class Sesion extends ChangeNotifier {
  Sesion._();
  static final Sesion instancia = Sesion._();

  String? _token;
  Usuario? usuario;
  bool cargando = true;

  String? get token => _token;
  bool get autenticado => usuario != null;
  bool get esOrganizador => usuario?.esOrganizador ?? false;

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
        }
      } catch (_) {
        _token = null;
        await prefs.remove('vive_santander_token');
      }
    }
    cargando = false;
    notifyListeners();
  }

  Future<void> entrar(String email, String password) async {
    final datos = await api.post('/auth/login', {'email': email, 'password': password});
    final persona = Usuario.desdeJson(Map<String, dynamic>.from(datos['usuario'] as Map));
    if (persona.esOrganizador) {
      throw ApiError(
        'Esta aplicación es para visitantes. Los organizadores gestionan sus eventos en la versión web.',
      );
    }
    await _guardar(datos);
  }

  Future<void> registrar(Map<String, dynamic> datosUsuario) async {
    final datos = await api.post('/auth/registro', {...datosUsuario, 'rol': 'visitante'});
    await _guardar(datos);
  }

  Future<void> _guardar(Map<String, dynamic> datos) async {
    _token = datos['token'] as String;
    usuario = Usuario.desdeJson(Map<String, dynamic>.from(datos['usuario'] as Map));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('vive_santander_token', _token!);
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
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('vive_santander_token');
    notifyListeners();
  }
}
