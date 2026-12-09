import 'package:flutter/material.dart';

import '../auth.dart';
import '../session.dart';
import '../util.dart';

class AuthFrame extends StatelessWidget {
  const AuthFrame({super.key, required this.title, this.subtitle, required this.child});
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = app.status?['store'];
    final logo = s is Map ? '${s['logo_url'] ?? ''}' : '';
    final name = s is Map ? '${s['store_name']}' : 'POS System';
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          width: 72, height: 72, color: Theme.of(context).colorScheme.primary,
                          child: logo.isNotEmpty
                              ? Image.network(logo, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.storefront, color: Colors.white, size: 40))
                              : const Icon(Icons.storefront, color: Colors.white, size: 40),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(name, textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)),
                    const SizedBox(height: 16),
                    Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                    if (subtitle != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(subtitle!, style: const TextStyle(color: Colors.black54))),
                    const SizedBox(height: 16),
                    child,
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false, _show = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _error = app.message;
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() { _busy = true; _error = null; });
    try {
      await app.signIn(_email.text.trim(), _password.text);
      if (mounted && app.phase == Phase.signedOut) setState(() => _error = app.message);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    final email = TextEditingController(text: _email.text.trim());
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('Reset your password'),
      content: TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email address')),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Send reset link'))],
    ));
    if (ok != true || !mounted) return;
    if (!emailRe.hasMatch(email.text.trim())) return showError(context, 'Enter a valid email address.');
    try {
      await firebaseAuth.sendPasswordReset(email.text.trim());
      if (mounted) showOk(context, 'If an account exists for ${email.text.trim()}, a reset link was sent. Check your spam folder too.');
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthFrame(
      title: 'Sign in',
      subtitle: 'Welcome back! Sign in to continue.',
      child: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextFormField(
              controller: _email, keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Email address', prefixIcon: Icon(Icons.mail_outline)),
              validator: (v) => emailRe.hasMatch(v!.trim()) ? null : 'Enter a valid email address.',
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password, obscureText: !_show, autofillHints: const [AutofillHints.password],
              decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(icon: Icon(_show ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => _show = !_show))),
              validator: (v) => v!.isEmpty ? 'Enter your password.' : null,
              onFieldSubmitted: (_) => _submit(),
            ),
            Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _forgot, child: const Text('Forgot password?'))),
            if (_error != null) Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
            FilledButton(
              onPressed: _busy ? null : _submit,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Login'),
            ),
            if (app.status?['setupCompleted'] == true) ...[
              const SizedBox(height: 12),
              Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
                const Text('New business? '),
                TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterScreen(finishing: false))),
                  child: const Text('Create a store account'),
                ),
              ]),
            ],
          ]),
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.finishing});
  final bool finishing;
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _c = {for (final k in ['name', 'email', 'password', 'confirm', 'store', 'contact', 'address']) k: TextEditingController()};
  String? _type;
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() { _busy = true; _error = null; });
    try {
      await app.register(
        finishing: widget.finishing,
        email: _c['email']!.text.trim().toLowerCase(),
        password: _c['password']!.text,
        fullName: _c['name']!.text.trim(),
        storeData: {
          'store_name': _c['store']!.text.trim(), 'business_type': _type ?? '', 'contact_number': _c['contact']!.text.trim(),
          'store_address': _c['address']!.text.trim(), 'timezone': 'Asia/Manila',
        },
      );
      if (mounted && !widget.finishing) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(String key, String label, {bool required = false, TextInputType? type, bool obscure = false, String? Function(String)? check}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: _c[key], keyboardType: type, obscureText: obscure,
          decoration: InputDecoration(labelText: required ? '$label *' : label),
          validator: (v) {
            if (required && v!.trim().isEmpty) return '$label is required.';
            return check?.call(v!);
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    final finishing = widget.finishing;
    final body = AuthFrame(
      title: finishing ? 'Finish creating your store' : 'Create your store account',
      subtitle: finishing ? 'Your login is ready. Tell us about your store to continue.'
          : 'Your products, sales and staff are private to your store.',
      child: Form(
        key: _form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('YOUR ACCOUNT', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black54)),
          const SizedBox(height: 8),
          _field('name', 'Your name', required: true),
          if (finishing)
            Padding(padding: const EdgeInsets.only(bottom: 12), child: Text('Signed in as ${firebaseAuth.currentUser?.email ?? ''}'))
          else ...[
            _field('email', 'Email address', required: true, type: TextInputType.emailAddress,
                check: (v) => emailRe.hasMatch(v.trim()) ? null : 'Enter a valid email address.'),
            _field('password', 'Password', required: true, obscure: true, check: passwordProblem),
            _field('confirm', 'Confirm password', required: true, obscure: true,
                check: (v) => v == _c['password']!.text ? null : 'Passwords do not match.'),
          ],
          const SizedBox(height: 4),
          const Text('YOUR STORE', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black54)),
          const SizedBox(height: 8),
          _field('store', 'Store name', required: true),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Business type'),
              items: [for (final t in businessTypes) DropdownMenuItem(value: t[0], child: Text(t[1]))],
              onChanged: (v) => setState(() => _type = v),
            ),
          ),
          _field('contact', 'Contact number', type: TextInputType.phone),
          _field('address', 'Store address'),
          const Text('Add your logo, tax and receipt settings later on the website (Settings).', style: TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 12),
          if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 12),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
          FilledButton(
            onPressed: _busy ? null : _submit,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(finishing ? 'Create my store' : 'Create account & store'),
          ),
          if (finishing) TextButton(onPressed: app.signOut, child: const Text('Use another account')),
        ]),
      ),
    );
    return body;
  }
}

class SetupOnWebScreen extends StatelessWidget {
  const SetupOnWebScreen({super.key});
  @override
  Widget build(BuildContext context) => AuthFrame(
        title: 'Finish setup on the website',
        subtitle: 'The first-time store setup is not finished yet. Open the POS website on a computer to create the administrator and store, then sign in here.',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FilledButton(onPressed: app.boot, child: const Text('Check again')),
          if (firebaseAuth.currentUser != null) TextButton(onPressed: app.signOut, child: const Text('Sign out')),
        ]),
      );
}

class FatalScreen extends StatelessWidget {
  const FatalScreen({super.key, required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(child: ErrorRetry(message, app.boot)),
      );
}
