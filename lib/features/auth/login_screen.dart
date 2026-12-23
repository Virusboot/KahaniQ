import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/kahaniq_colors.dart';
import '../../core/theme/kahaniq_typography.dart';
import '../../data/repositories/chat_wallet_repository.dart';
import '../../data/repositories/story_repository.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  bool _isRegister = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _usernameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    final username = _usernameCtrl.text.trim();

    if (email.isEmpty || password.length < 6) {
      setState(() => _error = 'Enter a valid email and password (6+ chars).');
      return;
    }
    if (_isRegister && username.length < 3) {
      setState(() => _error = 'Username must be at least 3 characters.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final api = ref.read(apiClientProvider);
      final res = _isRegister
          ? await api.post('/auth/register', {
              'email': email,
              'password': password,
              'username': username,
            })
          : await api.post('/auth/login', {
              'email': email,
              'password': password,
            });
      final token = res['accessToken'] as String?;
      if (token == null || token.isEmpty) {
        throw Exception('Missing access token');
      }
      api.setToken(token);
      ref.invalidate(currentUserProvider);
      ref.invalidate(conversationsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isRegister ? 'Account created!' : 'Signed in!'),
          ),
        );
        if (context.canPop()) {
          context.pop(true);
        } else {
          context.go('/home');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = _isRegister
              ? 'Could not create account. Try a different email/username.'
              : 'Invalid email or password.';
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KahaniQColors.background,
      appBar: AppBar(
        backgroundColor: KahaniQColors.background,
        elevation: 0,
        title: Text(
          _isRegister ? 'Create Account' : 'Sign In',
          style: KahaniQTypography.body.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Stories that remember you.',
                style: KahaniQTypography.body.copyWith(
                  color: KahaniQColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              if (_isRegister) ...[
                TextField(
                  controller: _usernameCtrl,
                  style: KahaniQTypography.body,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                style: KahaniQTypography.body,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _passwordCtrl,
                obscureText: true,
                style: KahaniQTypography.body,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: KahaniQTypography.body.copyWith(color: Colors.redAccent),
                ),
              ],
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_isRegister ? 'Create Account' : 'Sign In'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _loading
                    ? null
                    : () => setState(() {
                          _isRegister = !_isRegister;
                          _error = null;
                        }),
                child: Text(
                  _isRegister
                      ? 'Already have an account? Sign In'
                      : 'New to KahaniQ? Create Account',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
