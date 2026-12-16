import 'package:flutter/material.dart';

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
  bool _registro = false;
  bool _enviando = false;
  bool _aceptaPrivacidad = false;
  bool _mayorEdad = false;
  String? _error;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ingresar')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ChoiceChip(
                  label: const Text('Ingresar'),
                  selected: !_registro,
                  onSelected: (_) => setState(() => _registro = false),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Crear cuenta'),
                  selected: _registro,
                  onSelected: (_) => setState(() => _registro = true),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (!_registro) _formularioLogin() else _formularioRegistro(),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: rojo)),
            ],
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: arena, borderRadius: BorderRadius.circular(12)),
              child: const Text(
                'Esta aplicación es para visitantes. Si organizas eventos, gestiona tu agenda en la versión web de Vive Santander.',
                style: TextStyle(fontSize: 12.5, color: azul, height: 1.4),
              ),
            ),
            const SizedBox(height: 22),
            if (!_registro) ...[
              const Text('Cuenta de demostración', style: TextStyle(fontWeight: FontWeight.w700, color: azul)),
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
    );
  }

  Widget _formularioLogin() {
    return Form(
      key: _formLogin,
      child: Column(
        children: [
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(labelText: 'Correo electrónico'),
            validator: (v) => v == null || !v.contains('@') ? 'Escribe un correo válido' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Contraseña'),
            validator: (v) => v == null || v.length < 6 ? 'Mínimo 6 caracteres' : null,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _enviando ? null : _entrar,
            child: _enviando
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Entrar'),
          ),
        ],
      ),
    );
  }

  Widget _formularioRegistro() {
    return Form(
      key: _formRegistro,
      child: Column(
        children: [
          TextFormField(
            controller: _nombre,
            decoration: const InputDecoration(labelText: 'Nombre completo'),
            validator: (v) => v == null || v.trim().length < 3 ? 'Escribe tu nombre' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _emailR,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Correo electrónico'),
            validator: (v) => v == null || !v.contains('@') ? 'Escribe un correo válido' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _passwordR,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Contraseña (mínimo 6 caracteres)'),
            validator: (v) => v == null || v.length < 6 ? 'Mínimo 6 caracteres' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _municipio,
            decoration: const InputDecoration(labelText: 'Municipio (opcional)'),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: _aceptaPrivacidad,
            onChanged: _enviando ? null : (v) => setState(() => _aceptaPrivacidad = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text(
              'Acepto el aviso de privacidad: mis datos se usan para gestionar mi cuenta, mis reservas y recomendaciones (Ley 1581 de 2012).',
              style: TextStyle(fontSize: 12.5),
            ),
          ),
          CheckboxListTile(
            value: _mayorEdad,
            onChanged: _enviando ? null : (v) => setState(() => _mayorEdad = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text(
              'Confirmo que soy mayor de 18 años.',
              style: TextStyle(fontSize: 12.5),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: _enviando ? null : _registrar,
            child: _enviando
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Crear mi cuenta'),
          ),
        ],
      ),
    );
  }
}
