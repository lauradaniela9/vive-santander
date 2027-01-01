import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../api.dart';
import '../sesion.dart';

const _googleWebClientId = String.fromEnvironment(
  'GOOGLE_WEB_CLIENT_ID',
  defaultValue: '1070489616714-316djc3q02vs8307eotgucp4ibc6q7g4.apps.googleusercontent.com',
);

// Colores del diseño (pantalla login)
const _fondo = Color(0xFFFDF3E0);
const _verde = Color(0xFF085C42);
const _texto = Color(0xFF0B3D2E);
const _textoSec = Color(0xFF52605A);
const _naranja = Color(0xFFF36C16);
const _borde = Color(0xFFE6D3B3);
const _aviso = Color(0xFFFCE3CF);
const _cremaClaro = Color(0xFFFFFCF4);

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
      _error = null;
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
              Text('Hola $nombre. Para crear tu cuenta con Google necesitamos tu confirmaci\u00f3n:'),
              const SizedBox(height: 10),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: acepta,
                onChanged: (v) => setLocal(() => acepta = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Acepto la pol\u00edtica de privacidad y el tratamiento de datos.'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: mayor,
                onChanged: (v) => setLocal(() => mayor = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Confirmo que soy mayor de 18 a\u00f1os.'),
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
        throw ApiError('Google no devolvi\u00f3 un token de inicio de sesi\u00f3n. Verifica la configuraci\u00f3n.');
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
    final base = Theme.of(context);
    return Theme(
      data: base.copyWith(
        textSelectionTheme: const TextSelectionThemeData(cursorColor: _verde),
      ),
      child: Scaffold(
        backgroundColor: _fondo,
        body: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _encabezado(context),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                  child: _registro ? _contenidoRegistro() : _contenidoLogin(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _encabezado(BuildContext context) {
    return SizedBox(
      height: 190,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(color: _verde),
          Positioned(
            top: 24,
            left: 20,
            child: _botonVolver(),
          ),
          Positioned(
            top: 78,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Text(
                  'GuaneGo',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    color: _cremaClaro,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Eventos \u00b7 Turismo \u00b7 Cultura',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: _cremaClaro,
                  ),
                ),
              ],
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 44,
            child: _OndasEncabezado(),
          ),
        ],
      ),
    );
  }

  Widget _botonVolver() {
    return Tooltip(
      message: 'Volver',
      child: Semantics(
        button: true,
        label: 'Volver',
        child: Material(
          color: _cremaClaro,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.of(context).maybePop(),
            child: const SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: Text(
                  '\u2190',
                  style: TextStyle(fontSize: 22, color: _texto, height: 1),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _contenidoLogin() {
    return Form(
      key: _formLogin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Bienvenido de nuevo',
            style: GoogleFonts.poppins(fontSize: 25, fontWeight: FontWeight.w700, color: _texto, height: 1.2),
          ),
          const SizedBox(height: 14),
          Text(
            'Inicia sesi\u00f3n para descubrir Santander.',
            style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w400, color: _textoSec, height: 1.4),
          ),
          const SizedBox(height: 14),
          _etiqueta('Correo electr\u00f3nico'),
          const SizedBox(height: 6),
          _campo(
            controller: _email,
            pista: 'tucorreo@ejemplo.com',
            tipo: TextInputType.emailAddress,
            autofill: const [AutofillHints.email],
            validator: (v) => v == null || !v.contains('@') ? 'Escribe un correo v\u00e1lido' : null,
          ),
          const SizedBox(height: 14),
          _etiqueta('Contrase\u00f1a'),
          const SizedBox(height: 6),
          _campo(
            controller: _password,
            pista: 'Tu contrase\u00f1a',
            oculto: !_verPassword,
            autofill: const [AutofillHints.password],
            validator: (v) => v == null || v.length < 6 ? 'M\u00ednimo 6 caracteres' : null,
            sufijo: IconButton(
              onPressed: () => setState(() => _verPassword = !_verPassword),
              icon: Icon(_verPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: _textoSec),
              tooltip: _verPassword ? 'Ocultar contrase\u00f1a' : 'Mostrar contrase\u00f1a',
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 44,
            child: Row(
              children: [
                Expanded(child: _recordarmeCheck()),
                const SizedBox(width: 8),
                Flexible(
                  child: TextButton(
                    onPressed: _enviando
                        ? null
                        : () => ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Por ahora, contacta al soporte para recuperar tu contrase\u00f1a.')),
                            ),
                    style: TextButton.styleFrom(
                      foregroundColor: _verde,
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    child: const Text('\u00bfOlvidaste tu contrase\u00f1a?', textAlign: TextAlign.right),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _botonPrimario(texto: 'Iniciar sesi\u00f3n', onPressed: _enviando ? null : _entrar),
          if (_error != null) ...[
            const SizedBox(height: 14),
            _avisoError(_error!),
          ],
          const SizedBox(height: 14),
          _separadorGoogle(),
          const SizedBox(height: 14),
          _botonGoogle(),
          const SizedBox(height: 14),
          _enlaceRegistro(),
          const SizedBox(height: 14),
          _avisoVisitantes(),
          const SizedBox(height: 14),
          _botonDemo(),
        ],
      ),
    );
  }

  Widget _contenidoRegistro() {
    // Conserva la lógica/validaciones del registro, con el mismo lenguaje visual.
    return Form(
      key: _formRegistro,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Crea tu cuenta',
            style: GoogleFonts.poppins(fontSize: 25, fontWeight: FontWeight.w700, color: _texto, height: 1.2),
          ),
          const SizedBox(height: 14),
          Text(
            'Reg\u00edstrate para descubrir Santander a tu manera.',
            style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w400, color: _textoSec, height: 1.4),
          ),
          const SizedBox(height: 14),
          _etiqueta('Nombre completo'),
          const SizedBox(height: 6),
          _campo(
            controller: _nombre,
            pista: '\u00bfC\u00f3mo te llamas?',
            autofill: const [AutofillHints.name],
            validator: (v) => v == null || v.trim().length < 3 ? 'Escribe tu nombre' : null,
          ),
          const SizedBox(height: 14),
          _etiqueta('Correo electr\u00f3nico'),
          const SizedBox(height: 6),
          _campo(
            controller: _emailR,
            pista: 'tucorreo@ejemplo.com',
            tipo: TextInputType.emailAddress,
            autofill: const [AutofillHints.email],
            validator: (v) => v == null || !v.contains('@') ? 'Escribe un correo v\u00e1lido' : null,
          ),
          const SizedBox(height: 14),
          _etiqueta('Contrase\u00f1a'),
          const SizedBox(height: 6),
          _campo(
            controller: _passwordR,
            pista: 'M\u00ednimo 8 caracteres',
            oculto: !_verPasswordR,
            autofill: const [AutofillHints.newPassword],
            validator: (v) => v == null || v.length < 8 ? 'M\u00ednimo 8 caracteres' : null,
            sufijo: IconButton(
              onPressed: () => setState(() => _verPasswordR = !_verPasswordR),
              icon: Icon(_verPasswordR ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: _textoSec),
              tooltip: _verPasswordR ? 'Ocultar contrase\u00f1a' : 'Mostrar contrase\u00f1a',
            ),
          ),
          const SizedBox(height: 14),
          _etiqueta('Confirmar contrase\u00f1a'),
          const SizedBox(height: 6),
          _campo(
            controller: _passwordR2,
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
              icon: Icon(_verPasswordR2 ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: _textoSec),
              tooltip: _verPasswordR2 ? 'Ocultar contrase\u00f1a' : 'Mostrar contrase\u00f1a',
            ),
          ),
          const SizedBox(height: 14),
          _etiqueta('Municipio (opcional)'),
          const SizedBox(height: 6),
          _campo(controller: _municipio, pista: 'Ej.: Bucaramanga'),
          if (_categorias.isNotEmpty) ...[
            const SizedBox(height: 14),
            _etiqueta('\u00bfQu\u00e9 te interesa?'),
            const SizedBox(height: 6),
            Text('Elige tus intereses para personalizar tus recomendaciones.',
                style: GoogleFonts.poppins(fontSize: 12.5, color: _textoSec, height: 1.4)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _categorias.map((c) {
                final elegido = _intereses.contains(c.slug);
                return FilterChip(
                  label: Text(c.nombre),
                  selected: elegido,
                  labelStyle: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: elegido ? FontWeight.w700 : FontWeight.w500,
                    color: elegido ? Colors.white : _texto,
                  ),
                  side: BorderSide(color: elegido ? _verde : _borde),
                  selectedColor: _verde,
                  backgroundColor: Colors.white,
                  showCheckmark: false,
                  onSelected: _enviando
                      ? null
                      : (_) => setState(() {
                            if (!_intereses.remove(c.slug)) _intereses.add(c.slug);
                          }),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 14),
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
          if (_error != null) ...[
            const SizedBox(height: 14),
            _avisoError(_error!),
          ],
          const SizedBox(height: 14),
          _botonPrimario(texto: 'Crear mi cuenta', onPressed: _enviando ? null : _registrar),
          const SizedBox(height: 14),
          _separadorGoogle(),
          const SizedBox(height: 14),
          _botonGoogle(),
          const SizedBox(height: 14),
          _enlaceRegistro(),
          const SizedBox(height: 14),
          _avisoVisitantes(),
        ],
      ),
    );
  }

  Widget _etiqueta(String texto) {
    return Text(
      texto,
      style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: _texto),
    );
  }

  Widget _campo({
    required TextEditingController controller,
    required String pista,
    TextInputType? tipo,
    bool oculto = false,
    Iterable<String>? autofill,
    String? Function(String?)? validator,
    Widget? sufijo,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: tipo,
      obscureText: oculto,
      autofillHints: autofill,
      validator: validator,
      style: GoogleFonts.poppins(fontSize: 14, color: _texto),
      decoration: InputDecoration(
        hintText: pista,
        hintStyle: GoogleFonts.poppins(fontSize: 14, color: const Color(0xFF9A9A8E)),
        filled: true,
        fillColor: Colors.white,
        suffixIcon: sufijo,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        constraints: const BoxConstraints(minHeight: 50),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: _borde)),
        enabledBorder:
            OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: _borde)),
        focusedBorder:
            OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: _verde, width: 1.4)),
        errorBorder:
            OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFD65A4A))),
        focusedErrorBorder:
            OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFD65A4A), width: 1.4)),
      ),
    );
  }

  Widget _recordarmeCheck() {
    return InkWell(
      onTap: _enviando ? null : () => setState(() => _recordarme = !_recordarme),
      borderRadius: BorderRadius.circular(6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: Checkbox(
              value: _recordarme,
              onChanged: _enviando ? null : (v) => setState(() => _recordarme = v ?? false),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              side: const BorderSide(color: _verde, width: 1.4),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              fillColor: WidgetStateProperty.resolveWith(
                (s) => s.contains(WidgetState.selected) ? _verde : Colors.white,
              ),
              checkColor: Colors.white,
            ),
          ),
          const SizedBox(width: 8),
          Text('Recordarme', style: GoogleFonts.poppins(fontSize: 13, color: _textoSec)),
        ],
      ),
    );
  }

  Widget _casilla({required bool valor, required void Function(bool)? alCambiar, required String texto}) {
    return InkWell(
      onTap: alCambiar == null ? null : () => alCambiar(!valor),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: Checkbox(
                value: valor,
                onChanged: alCambiar == null ? null : (v) => alCambiar(v ?? false),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                side: const BorderSide(color: _verde, width: 1.4),
                fillColor: WidgetStateProperty.resolveWith(
                    (s) => s.contains(WidgetState.selected) ? _verde : Colors.white),
                checkColor: Colors.white,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 0),
                child: Text(texto, style: GoogleFonts.poppins(fontSize: 12.5, height: 1.4, color: _textoSec)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _botonPrimario({required String texto, required VoidCallback? onPressed}) {
    return SizedBox(
      height: 52,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: _naranja,
          foregroundColor: const Color(0xFF1F1200),
          disabledBackgroundColor: _naranja.withValues(alpha: .6),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
          textStyle: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700),
          elevation: 0,
        ),
        child: _enviando
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: Color(0xFF1F1200)))
            : Text(texto),
      ),
    );
  }

  Widget _separadorGoogle() {
    return Row(
      children: [
        const Expanded(child: Divider(color: _borde, thickness: 1, height: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('o contin\u00faa con', style: GoogleFonts.poppins(fontSize: 12, color: _textoSec)),
        ),
        const Expanded(child: Divider(color: _borde, thickness: 1, height: 1)),
      ],
    );
  }

  Widget _botonGoogle() {
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        key: const ValueKey('entrar-google'),
        onPressed: _enviando ? null : _entrarConGoogle,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF1F1F1F),
          minimumSize: const Size.fromHeight(52),
          side: const BorderSide(color: Color(0xFF747775), width: 1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
          textStyle: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            const _LogoGoogle(size: 22),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                'Continuar con Google',
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600, color: const Color(0xFF1F1F1F)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _enlaceRegistro() {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        Text(
          _registro ? '\u00bfYa tienes una cuenta?' : '\u00bfNo tienes una cuenta?',
          style: GoogleFonts.poppins(fontSize: 13, color: _textoSec),
        ),
        GestureDetector(
          key: const ValueKey('entrar-cambiar-modo'),
          onTap: _enviando ? null : () => _cambiarModo(!_registro),
          child: Text(
            _registro ? 'Inicia sesi\u00f3n' : 'Reg\u00edstrate',
            style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700, color: _verde),
          ),
        ),
      ],
    );
  }

  Widget _avisoVisitantes() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: _aviso, borderRadius: BorderRadius.circular(16)),
      child: Text(
        'Esta aplicaci\u00f3n es para visitantes. Si organizas eventos, gestiona tu agenda en la versi\u00f3n web de Vive Santander.',
        style: GoogleFonts.poppins(fontSize: 11.5, color: _texto, height: 1.45),
      ),
    );
  }

  Widget _botonDemo() {
    return SizedBox(
      height: 44,
      child: OutlinedButton(
        key: const ValueKey('entrar-demo'),
        onPressed: _enviando ? null : () => _usarDemo('visitante@vive.test', 'Demo1234'),
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: _verde,
          minimumSize: const Size.fromHeight(44),
          side: const BorderSide(color: _verde, width: 1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          textStyle: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        child: const Text('Entrar como visitante (demo)'),
      ),
    );
  }

  Widget _avisoError(String mensaje) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFFFFEAE8), borderRadius: BorderRadius.circular(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, size: 18, color: Color(0xFFD65A4A)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(mensaje, style: GoogleFonts.poppins(fontSize: 12.5, color: const Color(0xFFB83D30), fontWeight: FontWeight.w500, height: 1.4)),
          ),
        ],
      ),
    );
  }
}

class _OndasEncabezado extends StatelessWidget {
  const _OndasEncabezado();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _OndasPainter(),
      size: Size.infinite,
    );
  }
}

class _OndasPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // viewBox 0 0 390 44
    final sx = size.width / 390.0;
    final sy = size.height / 44.0;
    Path scalePath(Path p) {
      final m = Matrix4.identity()..scaleByDouble(sx, sy, 1.0, 1.0);
      return p.transform(m.storage);
    }

    final naranja = Path()
      ..moveTo(0, 4)
      ..cubicTo(90, 0, 150, 34, 240, 30)
      ..cubicTo(330, 26, 350, 6, 390, 2)
      ..lineTo(390, 44)
      ..lineTo(0, 44)
      ..close();
    canvas.drawPath(scalePath(naranja), Paint()..color = const Color(0xFFFF9914));

    final crema = Path()
      ..moveTo(0, 18)
      ..cubicTo(90, 12, 150, 44, 240, 40)
      ..cubicTo(330, 36, 350, 20, 390, 16)
      ..lineTo(390, 44)
      ..lineTo(0, 44)
      ..close();
    canvas.drawPath(scalePath(crema), Paint()..color = const Color(0xFFFDF3E0));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Logo oficial de Google (G multicolor) dibujado en vector.
class _LogoGoogle extends StatelessWidget {
  const _LogoGoogle({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    void drawPath(String d, Color color) {
      final p = _parseSvgPath(d, s);
      canvas.drawPath(p, Paint()..color = color..style = PaintingStyle.fill);
    }

    // Official Google G paths (24x24 viewBox)
    drawPath('M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92a5.06 5.06 0 0 1-2.2 3.32v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.1z', const Color(0xFF4285F4));
    drawPath('M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z', const Color(0xFF34A853));
    drawPath('M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.07H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.93l2.85-2.22.81-.62z', const Color(0xFFFBBC05));
    drawPath('M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.07l3.66 2.84c.87-2.6 3.3-4.53 6.16-4.53z', const Color(0xFFEA4335));
  }

  Path _parseSvgPath(String d, double s) {
    final path = Path();
    final tokens = RegExp(r'([A-Za-z])|(-?\d*\.?\d+)').allMatches(d).map((m) => m.group(0)!).toList();
    int i = 0;
    String cmd = '';
    double lastX = 0, lastY = 0;
    double readNum() => double.parse(tokens[i++]) * s;
    double readRaw() => double.parse(tokens[i++]);
    bool isCmd(String t) => RegExp(r'^[A-Za-z]$').hasMatch(t);
    while (i < tokens.length) {
      if (isCmd(tokens[i])) {
        cmd = tokens[i++];
      }
      switch (cmd) {
        case 'M':
          lastX = readNum();
          lastY = readNum();
          path.moveTo(lastX, lastY);
          cmd = 'L';
          break;
        case 'm':
          lastX += readNum();
          lastY += readNum();
          path.moveTo(lastX, lastY);
          cmd = 'l';
          break;
        case 'L':
          lastX = readNum();
          lastY = readNum();
          path.lineTo(lastX, lastY);
          break;
        case 'l':
          lastX += readNum();
          lastY += readNum();
          path.lineTo(lastX, lastY);
          break;
        case 'H':
          lastX = readNum();
          path.lineTo(lastX, lastY);
          break;
        case 'h':
          lastX += readNum();
          path.lineTo(lastX, lastY);
          break;
        case 'V':
          lastY = readNum();
          path.lineTo(lastX, lastY);
          break;
        case 'v':
          lastY += readNum();
          path.lineTo(lastX, lastY);
          break;
        case 'C':
          final x1 = readNum();
          final y1 = readNum();
          final x2 = readNum();
          final y2 = readNum();
          lastX = readNum();
          lastY = readNum();
          path.cubicTo(x1, y1, x2, y2, lastX, lastY);
          break;
        case 'c':
          final x1 = lastX + readNum();
          final y1 = lastY + readNum();
          final x2 = lastX + readNum();
          final y2 = lastY + readNum();
          lastX += readNum();
          lastY += readNum();
          path.cubicTo(x1, y1, x2, y2, lastX, lastY);
          break;
        case 'S':
          final x2 = readNum();
          final y2 = readNum();
          lastX = readNum();
          lastY = readNum();
          path.cubicTo(x2, y2, x2, y2, lastX, lastY);
          break;
        case 's':
          final x2 = lastX + readNum();
          final y2 = lastY + readNum();
          lastX += readNum();
          lastY += readNum();
          path.cubicTo(x2, y2, x2, y2, lastX, lastY);
          break;
        case 'A':
          final rx = readNum();
          final ry = readNum();
          final rot = readRaw();
          final large = readRaw() != 0;
          final sweep = readRaw() != 0;
          lastX = readNum();
          lastY = readNum();
          path.arcToPoint(Offset(lastX, lastY), radius: Radius.elliptical(rx.abs(), ry.abs()), rotation: rot, largeArc: large, clockwise: sweep);
          break;
        case 'a':
          final rx = readNum();
          final ry = readNum();
          final rot = readRaw();
          final large = readRaw() != 0;
          final sweep = readRaw() != 0;
          lastX += readNum();
          lastY += readNum();
          path.arcToPoint(Offset(lastX, lastY), radius: Radius.elliptical(rx.abs(), ry.abs()), rotation: rot, largeArc: large, clockwise: sweep);
          break;
        case 'Z':
        case 'z':
          path.close();
          break;
        default:
          if (i < tokens.length && !isCmd(tokens[i])) {
            i++;
          } else if (i < tokens.length) {
            cmd = tokens[i++];
          } else {
            i++;
          }
      }
    }
    return path;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
