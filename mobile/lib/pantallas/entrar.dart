import 'package:flutter/material.dart';

import '../api.dart';
import '../sesion.dart';
import '../util.dart';

class PantallaEntrar extends StatefulWidget {
  const PantallaEntrar({super.key});

  @override
  State<PantallaEntrar> createState() => _PantallaEntrarState();
}

class _PantallaEntrarState extends State<PantallaEntrar> {
  final _formLogin = GlobalKey<FormState>();
  final _formRegistro = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _nombre = TextEditingController();
  final _municipio = TextEditingController();
  final _emailR = TextEditingController();
  final _passwordR = TextEditingController();
  final Set<String> _intereses = {};
  List<Categoria> _categorias = [];
  bool _registro = false;
  bool _enviando = false;
  bool _aceptaPrivacidad = false;
  bool _mayorEdad = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarCategorias();
  }

  Future<void> _cargarCategorias() async {
    try {
      final datos = await Sesion.instancia.api.get('/categorias');
      if (!mounted) return;
      setState(() {
        _categorias = (datos['categorias'] as List)
            .map((c) => Categoria.desdeJson(Map<String, dynamic>.from(c as Map)))
            .toList();
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _nombre.dispose();
    _municipio.dispose();
    _emailR.dispose();
    _passwordR.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!_formLogin.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await Sesion.instancia.entrar(_email.text.trim(), _password.text);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _registrar() async {
    if (!_formRegistro.currentState!.validate()) return;
    if (!_aceptaPrivacidad) {
      setState(() => _error = 'Debes aceptar el aviso de privacidad.');
      return;
    }
    if (!_mayorEdad) {
      setState(() => _error = 'Debes confirmar que eres mayor de edad.');
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await Sesion.instancia.registrar({
        'nombre': _nombre.text.trim(),
        'email': _emailR.text.trim(),
        'password': _passwordR.text,
        'municipio': _municipio.text.trim(),
        'preferencias': _intereses.toList(),
        'acepta_privacidad': _aceptaPrivacidad,
        'mayor_edad': _mayorEdad,
      });
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  void _usarDemo(String email, String password) {
    setState(() {
      _registro = false;
      _email.text = email;
      _password.text = password;
    });
  }

  void _cambiarModo(bool registro) {
    if (_enviando) return;
    setState(() {
      _registro = registro;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(alignment: Alignment.centerLeft, child: _botonVolver()),
                    const SizedBox(height: 18),
                    _marca(),
                    const SizedBox(height: 14),
                    const Text(
                      'Descubre los eventos de Santander',
                      style: TextStyle(
                          fontSize: 28, fontWeight: FontWeight.w800, color: textoOscuro, height: 1.15, letterSpacing: -0.6),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _registro
                          ? 'Crea tu cuenta y encuentra planes cerca de ti.'
                          : 'Ingresa y encuentra planes cerca de ti.',
                      style: const TextStyle(fontSize: 14.5, color: grisTexto, height: 1.45),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        _pestana('Entrar', !_registro, () => _cambiarModo(false)),
                        const SizedBox(width: 8),
                        _pestana('Crear cuenta', _registro, () => _cambiarModo(true)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (!_registro) _formularioLogin() else _formularioRegistro(),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      _avisoError(_error!),
                    ],
                    const SizedBox(height: 16),
                    _avisoVisitantes(),
                    if (!_registro) ...[
                      const SizedBox(height: 20),
                      const Text('Cuenta de demostración',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: teal)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ActionChip(
                            label: const Text('Visitante'),
                            onPressed: () => _usarDemo('visitante@vive.test', 'Demo1234'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: FilledButton(
                onPressed: _enviando ? null : (_registro ? _registrar : _entrar),
                child: _enviando
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(_registro ? 'Crear mi cuenta' : 'Entrar'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _botonVolver() {
    return Tooltip(
      message: 'Volver',
      child: Material(
        color: Colors.white,
        shape: const StadiumBorder(side: BorderSide(color: bordeCalido)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).maybePop(),
          child: const Padding(
            padding: EdgeInsets.fromLTRB(14, 9, 18, 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.arrow_back, size: 18, color: textoOscuro),
                SizedBox(width: 6),
                Text('Volver', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textoOscuro)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _marca() {
    return const Row(
      children: [
        Icon(Icons.location_on_outlined, size: 30, color: terracota),
        SizedBox(width: 6),
        Text('GuaneGo', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: teal, letterSpacing: -0.6)),
      ],
    );
  }

  Widget _pestana(String texto, bool activa, VoidCallback alPulsar) {
    return Material(
      color: activa ? teal : Colors.white,
      shape: StadiumBorder(side: BorderSide(color: activa ? teal : bordeCalido)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alPulsar,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          child: Text(
            texto,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: activa ? Colors.white : textoOscuro),
          ),
        ),
      ),
    );
  }

  Widget _campo({
    required TextEditingController controller,
    required String etiqueta,
    required String pista,
    TextInputType? tipo,
    bool oculto = false,
    Iterable<String>? autofill,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(etiqueta, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textoOscuro)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: tipo,
          obscureText: oculto,
          autofillHints: autofill,
          validator: validator,
          style: const TextStyle(fontSize: 15, color: textoOscuro),
          decoration: InputDecoration(hintText: pista),
        ),
      ],
    );
  }

  Widget _casilla({required bool valor, required void Function(bool)? alCambiar, required String texto}) {
    return InkWell(
      onTap: alCambiar == null ? null : () => alCambiar(!valor),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: Checkbox(
                value: valor,
                onChanged: alCambiar == null ? null : (v) => alCambiar(v ?? false),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                side: const BorderSide(color: grisSuave, width: 1.4),
                fillColor: WidgetStateProperty.resolveWith(
                    (estados) => estados.contains(WidgetState.selected) ? teal : Colors.transparent),
                checkColor: Colors.white,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Text(texto, style: const TextStyle(fontSize: 12.5, height: 1.4, color: grisTexto)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _avisoError(String mensaje) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: rojo.withValues(alpha: .08), borderRadius: BorderRadius.circular(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, size: 18, color: rojo),
          const SizedBox(width: 8),
          Expanded(
            child: Text(mensaje,
                style: const TextStyle(fontSize: 12.5, color: rojo, fontWeight: FontWeight.w600, height: 1.4)),
          ),
        ],
      ),
    );
  }

  Widget _avisoVisitantes() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: durazno, borderRadius: BorderRadius.circular(14)),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 18, color: teal),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Esta aplicación es para visitantes. Si organizas eventos, gestiona tu agenda en la versión web de Vive Santander.',
              style: TextStyle(fontSize: 12.5, color: teal, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formularioLogin() {
    return Form(
      key: _formLogin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _campo(
            controller: _email,
            etiqueta: 'Correo electrónico',
            pista: 'tucorreo@ejemplo.com',
            tipo: TextInputType.emailAddress,
            autofill: const [AutofillHints.email],
            validator: (v) => v == null || !v.contains('@') ? 'Escribe un correo válido' : null,
          ),
          const SizedBox(height: 14),
          _campo(
            controller: _password,
            etiqueta: 'Contraseña',
            pista: 'Tu contraseña',
            oculto: true,
            autofill: const [AutofillHints.password],
            validator: (v) => v == null || v.length < 6 ? 'Mínimo 6 caracteres' : null,
          ),
        ],
      ),
    );
  }

  Widget _formularioRegistro() {
    return Form(
      key: _formRegistro,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _campo(
            controller: _nombre,
            etiqueta: 'Nombre completo',
            pista: '¿Cómo te llamas?',
            autofill: const [AutofillHints.name],
            validator: (v) => v == null || v.trim().length < 3 ? 'Escribe tu nombre' : null,
          ),
          const SizedBox(height: 14),
          _campo(
            controller: _emailR,
            etiqueta: 'Correo electrónico',
            pista: 'tucorreo@ejemplo.com',
            tipo: TextInputType.emailAddress,
            autofill: const [AutofillHints.email],
            validator: (v) => v == null || !v.contains('@') ? 'Escribe un correo válido' : null,
          ),
          const SizedBox(height: 14),
          _campo(
            controller: _passwordR,
            etiqueta: 'Contraseña',
            pista: 'Mínimo 8 caracteres',
            oculto: true,
            autofill: const [AutofillHints.newPassword],
            validator: (v) => v == null || v.length < 8 ? 'Mínimo 8 caracteres' : null,
          ),
          const SizedBox(height: 14),
          _campo(
            controller: _municipio,
            etiqueta: 'Municipio (opcional)',
            pista: 'Ej.: Bucaramanga',
          ),
          if (_categorias.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text('¿Qué te interesa?', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textoOscuro)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _categorias.map((c) {
                final elegido = _intereses.contains(c.slug);
                return FilterChip(
                  label: Text(c.nombre),
                  selected: elegido,
                  labelStyle: TextStyle(
                    fontSize: 13,
                    fontWeight: elegido ? FontWeight.w700 : FontWeight.w600,
                    color: elegido ? Colors.white : textoOscuro,
                  ),
                  side: BorderSide(color: elegido ? teal : bordeCalido),
                  onSelected: _enviando
                      ? null
                      : (_) => setState(() {
                            if (!_intereses.remove(c.slug)) _intereses.add(c.slug);
                          }),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 8),
          _casilla(
            valor: _aceptaPrivacidad,
            alCambiar: _enviando ? null : (v) => setState(() => _aceptaPrivacidad = v),
            texto:
                'Acepto el aviso de privacidad: mis datos se usan para gestionar mi cuenta, mis reservas y recomendaciones (Ley 1581 de 2012).',
          ),
          _casilla(
            valor: _mayorEdad,
            alCambiar: _enviando ? null : (v) => setState(() => _mayorEdad = v),
            texto: 'Confirmo que soy mayor de 18 años.',
          ),
        ],
      ),
    );
  }
}
