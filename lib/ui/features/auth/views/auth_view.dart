import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/spirals_theme.dart';
import '../../../core/widgets/glass_components.dart';
import '../../../core/state/spirals_store.dart';

class AuthView extends StatefulWidget {
  const AuthView({super.key, required this.store});

  final SpiralsStore store;

  @override
  State<AuthView> createState() => _AuthViewState();
}

class _AuthViewState extends State<AuthView> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isRegister = false;
  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (email.isEmpty || pass.length < 6) {
      setState(() => _error = 'Enter a valid email and 6+ character password.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      if (_isRegister) {
        await widget.store.registerWithEmail(email, pass);
      } else {
        await widget.store.signInWithEmail(email, pass);
      }
    } catch (e) {
      if (mounted) setState(() => _error = _cleanAuthError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submitGoogle() async {
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      await widget.store.signInWithGoogle();
    } catch (e) {
      if (mounted) setState(() => _error = _cleanAuthError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'Enter your email first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.store.sendPasswordReset(email);
      if (mounted) setState(() => _info = 'Reset link sent.');
    } catch (e) {
      if (mounted) setState(() => _error = _cleanAuthError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _cleanAuthError(Object e) {
    final raw = e.toString();
    final idx = raw.indexOf(']');
    if (idx != -1 && idx + 1 < raw.length) {
      return raw.substring(idx + 1).trim();
    }
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StudioBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      CupertinoIcons.guitars,
                      size: 34,
                      color: SpiralsColors.accent,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'SPIRALS',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            letterSpacing: 6,
                            fontWeight: FontWeight.w300,
                          ),
                    ),
                    const SizedBox(height: 6),
                    const EyebrowLabel('Cloud Practice Studio'),
                    const SizedBox(height: 28),
                    GlassCard(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            height: 46,
                            child: OutlinedButton.icon(
                              onPressed: _busy ? null : _submitGoogle,
                              icon: const Icon(
                                CupertinoIcons.globe,
                                size: 17,
                                color: SpiralsColors.textPrimary,
                              ),
                              label: const Text('Continue with Google'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: SpiralsColors.textPrimary,
                                side: const BorderSide(
                                  color: SpiralsColors.hairlineStrong,
                                  width: 0.7,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              const Expanded(
                                child: Divider(
                                  color: SpiralsColors.hairline,
                                  thickness: 0.5,
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  'OR',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ),
                              const Expanded(
                                child: Divider(
                                  color: SpiralsColors.hairline,
                                  thickness: 0.5,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          TextField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            decoration: const InputDecoration(
                              hintText: 'Email',
                              prefixIcon: Icon(
                                CupertinoIcons.mail,
                                size: 16,
                                color: SpiralsColors.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _passCtrl,
                            obscureText: true,
                            onSubmitted: (_) => _submitEmail(),
                            decoration: const InputDecoration(
                              hintText: 'Password',
                              prefixIcon: Icon(
                                CupertinoIcons.lock,
                                size: 16,
                                color: SpiralsColors.textMuted,
                              ),
                            ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              _error!,
                              style: const TextStyle(
                                color: SpiralsColors.rose,
                                fontSize: 12,
                              ),
                            ),
                          ],
                          if (_info != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              _info!,
                              style: const TextStyle(
                                color: SpiralsColors.sage,
                                fontSize: 12,
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          SizedBox(
                            height: 46,
                            child: FilledButton(
                              onPressed: _busy ? null : _submitEmail,
                              style: FilledButton.styleFrom(
                                backgroundColor: SpiralsColors.accent,
                                foregroundColor: SpiralsColors.canvas,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: _busy
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 1.8,
                                        color: SpiralsColors.canvas,
                                      ),
                                    )
                                  : Text(
                                      _isRegister ? 'Create Account' : 'Sign In',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => setState(() {
                                          _isRegister = !_isRegister;
                                          _error = null;
                                        }),
                                child: Text(
                                  _isRegister ? 'Have an account?' : 'New user?',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: SpiralsColors.textSecondary,
                                  ),
                                ),
                              ),
                              if (!_isRegister)
                                TextButton(
                                  onPressed: _busy ? null : _forgotPassword,
                                  child: const Text(
                                    'Reset',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: SpiralsColors.textMuted,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
