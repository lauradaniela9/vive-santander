import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../api.dart';
import '../sesion.dart';
import '../util.dart';

const _googleWebClientId =
    String.fromEnvironment('GOOGLE_WEB_CLIENT_ID', defaultValue: '1070489616714-316djc3q02vs8307eotgucp4ibc6q7g4.apps.googleusercontent.com');

Future<void> mostrarAvisoInvitado(BuildContext context) async {
  final accion = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('\u00a1\u00danete a Vive Santander!'),
      content: const Text('Crea tu cuenta o inicia sesi\u00f3n para disfrutar de todas las funcionalidades.'),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancelar'),
        ),
        OutlinedButton(
          onPressed: () => Navigator.of(ctx).pop('registro'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
          child: const Text('Registrarme'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop('login'),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          child: const Text('Iniciar sesi\u00f3n'),
        ),
      ],
    ),
  );
  if (accion == null || !context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => PantallaEntrar(inicioRegistro: accion == 'registro')),
  );
}

class PantallaEntrar extends StatefulWidget {
  const PantallaEntrar({super.key, this.inicioRegistro = false, this.iniciarEnRegistro = false});

  final bool inicioRegistro;
  final bool iniciarEnRegistro;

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
  final _passwordR2 = TextEditingController();
  final Set<String> _intereses = {};
  List<Categoria> _categorias = [];
  bool _registro = false;
  bool _enviando = false;
  bool _recordarme = true;
  bool _verPassword = false;
  bool _verPasswordR = false;
  bool _verPasswordR2 = false;
  bool _aceptaPrivacidad = false;
  bool _mayorEdad = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _registro = widget.inicioRegistro || widget.iniciarEnRegistro;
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
    _passwordR2.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!_formLogin.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await Sesion.instancia.entrar(_email.text.trim(), _password.text, recordar: _recordarme);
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
      setState(() => _error = 'Debes aceptar los t\u00e9rminos y el aviso de privacidad.');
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

  Future<bool> _confirmarConsentimientoGoogle(String nombre) async {
    var acepta = false;
    var mayor = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Completa tu registro'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Hola $nombre. Para crear tu cuenta con Google necesitamos tu confirmaci?n:'),
              const SizedBox(height: 10),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: acepta,
                onChanged: (v) => setLocal(() => acepta = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Acepto la pol?tica de privacidad y el tratamiento de datos.'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: mayor,
                onChanged: (v) => setLocal(() => mayor = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Confirmo que soy mayor de 18 a?os.'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            FilledButton(
              onPressed: (acepta && mayor) ? () => Navigator.pop(ctx, true) : null,
              child: const Text('Continuar'),
            ),
          ],
        ),
      ),
    );
    return ok == true;
  }

  Future<void> _entrarConGoogle() async {
    setState(() {
      _enviando = true;
      _error = null;
    });
    final google = GoogleSignIn(serverClientId: _googleWebClientId);
    try {
      final cuenta = await google.signIn();
      if (cuenta == null) return; // cancelado
      final auth = await cuenta.authentication;
      final idToken = auth.idToken;
      if (idToken == null) {
        throw ApiError('Google no devolvi? un token de inicio de sesi?n. Verifica la configuraci?n.');
      }
      try {
        await Sesion.instancia.entrarConGoogle(idToken: idToken, recordar: _recordarme);
      } on ApiError catch (e) {
        if (e.estado == 412) {
          final nombre = cuenta.displayName ?? cuenta.email;
          final ok = await _confirmarConsentimientoGoogle(nombre);
          if (!ok) return;
          await Sesion.instancia.entrarConGoogle(
            idToken: idToken,
            recordar: _recordarme,
            aceptaPrivacidad: true,
            mayorEdad: true,
          );
        } else {
          rethrow;
        }
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      await google.signOut().catchError((_) => null);
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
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
                    Text(
                      _registro ? 'Crea tu cuenta' : 'Bienvenido de nuevo',
                      style: const TextStyle(
                          fontSize: 30, fontWeight: FontWeight.w800, color: textoOscuro, height: 1.15, letterSpacing: -0.6),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _registro
                          ? 'Reg\u00edstrate para descubrir Santander a tu manera.'
                          : 'Inicia sesi\u00f3n para descubrir Santander.',
                      style: const TextStyle(fontSize: 14.5, color: grisTexto, height: 1.45),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _pestana('Iniciar sesi\u00f3n', !_registro, () => _cambiarModo(false)),
                        _pestana('Registrarse', _registro, () => _cambiarModo(true)),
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
                      const SizedBox(height: 18),
                      _cambioModo(),
                      const SizedBox(height: 10),
                      const Text('Cuenta de demostraci\u00f3n',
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
                    ] else ...[
                      const SizedBox(height: 10),
                      _cambioModo(),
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
                    : Text(_registro ? 'Crear mi cuenta' : 'Iniciar sesi\u00f3n'),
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

  Widget _cambioModo() {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          _registro ? '\u00bfYa tienes una cuenta?' : '\u00bfNo tienes una cuenta?',
          style: const TextStyle(fontSize: 13.5, color: grisTexto),
        ),
        TextButton(
          key: const ValueKey('entrar-cambiar-modo'),
          onPressed: _enviando ? null : () => _cambiarModo(!_registro),
          child: Text(_registro ? 'Inicia sesi\u00f3n' : 'Reg\u00edstrate'),
        ),
      ],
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
    Widget? sufijo,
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
          decoration: InputDecoration(hintText: pista, suffixIcon: sufijo),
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

  Widget _botonGoogle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: const [
            Expanded(child: Divider(color: bordeCalido)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: Text('o contin?a con', style: TextStyle(color: grisTexto, fontSize: 12.5)),
            ),
            Expanded(child: Divider(color: bordeCalido)),
          ],
        ),
        const SizedBox(height: 14),
        OutlinedButton(
          key: const ValueKey('entrar-google'),
          onPressed: _enviando ? null : _entrarConGoogle,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            backgroundColor: Colors.white,
            foregroundColor: textoOscuro,
            side: const BorderSide(color: bordeCalido, width: 1.4),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              _IconoGoogle(),
              SizedBox(width: 10),
              Text('Continuar con Google', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ],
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
              'Esta aplicaci\u00f3n es para visitantes. Si organizas eventos, gestiona tu agenda en la versi\u00f3n web de Vive Santander.',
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
            etiqueta: 'Correo electr\u00f3nico',
            pista: 'tucorreo@ejemplo.com',
            tipo: TextInputType.emailAddress,
            autofill: const [AutofillHints.email],
            validator: (v) => v == null || !v.contains('@') ? 'Escribe un correo v\u00e1lido' : null,
          ),
          const SizedBox(height: 14),
          _campo(
            controller: _password,
            etiqueta: 'Contrase\u00f1a',
            pista: 'Tu contrase\u00f1a',
            oculto: !_verPassword,
            autofill: const [AutofillHints.password],
            validator: (v) => v == null || v.length < 6 ? 'M\u00ednimo 6 caracteres' : null,
            sufijo: IconButton(
              onPressed: () => setState(() => _verPassword = !_verPassword),
              icon: Icon(_verPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: grisTexto),
              tooltip: _verPassword ? 'Ocultar contrase\u00f1a' : 'Mostrar contrase\u00f1a',
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _casilla(
                valor: _recordarme,
                alCambiar: _enviando ? null : (v) => setState(() => _recordarme = v),
                texto: 'Recordarme',
              ),
              TextButton(
                onPressed: _enviando
                    ? null
                    : () => ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Por ahora, contacta al soporte para recuperar tu contrase\u00f1a.')),
                        ),
                child: const Text('\u00bfOlvidaste tu contrase\u00f1a?'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _botonGoogle(),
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
            pista: '\u00bfC\u00f3mo te llamas?',
            autofill: const [AutofillHints.name],
            validator: (v) => v == null || v.trim().length < 3 ? 'Escribe tu nombre' : null,
          ),
          const SizedBox(height: 14),
          _campo(
            controller: _emailR,
            etiqueta: 'Correo electr\u00f3nico',
            pista: 'tucorreo@ejemplo.com',
            tipo: TextInputType.emailAddress,
            autofill: const [AutofillHints.email],
            validator: (v) => v == null || !v.contains('@') ? 'Escribe un correo v\u00e1lido' : null,
          ),
          const SizedBox(height: 14),
          _campo(
            controller: _passwordR,
            etiqueta: 'Contrase\u00f1a',
            pista: 'M\u00ednimo 8 caracteres',
            oculto: !_verPasswordR,
            autofill: const [AutofillHints.newPassword],
            validator: (v) => v == null || v.length < 8 ? 'M\u00ednimo 8 caracteres' : null,
            sufijo: IconButton(
              onPressed: () => setState(() => _verPasswordR = !_verPasswordR),
              icon: Icon(_verPasswordR ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: grisTexto),
              tooltip: _verPasswordR ? 'Ocultar contrase\u00f1a' : 'Mostrar contrase\u00f1a',
            ),
          ),
          const SizedBox(height: 14),
          _campo(
            controller: _passwordR2,
            etiqueta: 'Confirmar contrase\u00f1a',
            pista: 'Repite tu contrase\u00f1a',
            oculto: !_verPasswordR2,
            autofill: const [AutofillHints.newPassword],
            validator: (v) {
              if (v == null || v.isEmpty) return 'Confirma tu contrase\u00f1a';
              if (v != _passwordR.text) return 'Las contrase\u00f1as no coinciden';
              return null;
            },
            sufijo: IconButton(
              onPressed: () => setState(() => _verPasswordR2 = !_verPasswordR2),
              icon: Icon(_verPasswordR2 ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: grisTexto),
              tooltip: _verPasswordR2 ? 'Ocultar contrase\u00f1a' : 'Mostrar contrase\u00f1a',
            ),
          ),
          const SizedBox(height: 14),
          _campo(
            controller: _municipio,
            etiqueta: 'Municipio (opcional)',
            pista: 'Ej.: Bucaramanga',
          ),
          if (_categorias.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text('\u00bfQu\u00e9 te interesa?',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textoOscuro)),
            const SizedBox(height: 4),
            const Text('Elige tus intereses para personalizar tus recomendaciones.',
                style: TextStyle(fontSize: 12.5, color: grisTexto)),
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
          const SizedBox(height: 10),
          _casilla(
            valor: _aceptaPrivacidad,
            alCambiar: _enviando ? null : (v) => setState(() => _aceptaPrivacidad = v),
            texto:
                'Acepto los t\u00e9rminos y condiciones y el aviso de privacidad (Ley 1581 de 2012) para gestionar mi cuenta, reservas y recomendaciones.',
          ),
          _casilla(
            valor: _mayorEdad,
            alCambiar: _enviando ? null : (v) => setState(() => _mayorEdad = v),
            texto: 'Confirmo que soy mayor de 18 a\u00f1os.',
          ),
          const SizedBox(height: 18),
          _botonGoogle(),
        ],
      ),
    );
  }
}

class _IconoGoogle extends StatelessWidget {
  const _IconoGoogle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
      ),
      child: const Text(
        'G',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: Color(0xFF4285F4),
          height: 1,
        ),
      ),
    );
  }
}
