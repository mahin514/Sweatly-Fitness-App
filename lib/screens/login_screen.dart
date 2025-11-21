import 'package:flutter/material.dart';
import 'package:sweatly/app_router.dart';

// 🔥 Firebase
import 'package:firebase_auth/firebase_auth.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController(text: '');
  final _pwdCtrl = TextEditingController(text: '');
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _pwdCtrl.dispose();
    super.dispose();
  }

  // ---- Helpers UI ----
  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        showCloseIcon: true,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  String _friendlyError(String code) {
    switch (code) {
      case 'user-not-found':
        return 'Aucun compte inscrit avec cet e-mail.';
      case 'wrong-password':
        return 'Mot de passe incorrect.';
      case 'invalid-email':
        return 'Adresse e-mail invalide.';
      case 'user-disabled':
        return 'Ce compte a été désactivé.';
      case 'too-many-requests':
        return 'Trop de tentatives. Réessaie dans quelques minutes.';
      case 'network-request-failed':
        return 'Pas de connexion Internet. Vérifie ta connexion.';
      case 'invalid-credential':
        return 'Identifiants invalides. Vérifie l’e-mail et le mot de passe.';
      default:
        return "Connexion impossible. ($code)";
    }
  }

  // ---- Auth ----
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _pwdCtrl.text.trim(),
      );

      if (!mounted) return;
      _showSnack('Bienvenue ${cred.user?.email ?? ''} 👋');
      Navigator.pushReplacementNamed(context, AppRouter.home);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _showSnack(_friendlyError(e.code));
    } catch (e) {
      if (!mounted) return;
      _showSnack('Erreur inattendue : $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
          children: [
            // --- Logo + Nom app ---
            Center(
              child: Column(
                children: [
                  Image.asset(
                    'assets/logo.png',
                    height: 56,
                    errorBuilder: (_, __, ___) => const Icon(Icons.autorenew, size: 56),
                  ),
                  const SizedBox(height: 6),
                  Text('Sweatly', style: Theme.of(context).textTheme.titleMedium),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Text('Connexion', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
      

            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: UnderlineInputBorder(),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Email requis';
                      final ok = RegExp(r'^\S+@\S+\.\S+$').hasMatch(v.trim());
                      return ok ? null : 'Email invalide';
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _pwdCtrl,
                    obscureText: _obscure,
                    decoration: InputDecoration(
                      labelText: 'Mot de passe',
                      border: const UnderlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) => (v == null || v.length < 6) ? 'Min. 6 caractères' : null,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
            SizedBox(
              height: 48,
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: _loading ? null : _submit,
                child: _loading ? const CircularProgressIndicator() : const Text('Connexion'),
              ),
            ),

            const SizedBox(height: 16),
            Center(
              child: Text(
                'Connexion avec les réseaux sociaux',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
              ),
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: _SocialButton(
                    label: 'Google',
                    assetPath: 'assets/google.png',
                    bg: cs.surface,
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Google: à venir')),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SocialButton(
                    label: 'Tiktok',
                    assetPath: 'assets/tiktok.png',
                    bg: Colors.black,
                    fg: Colors.white,
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('TikTok: à venir')),
                      );
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  child: const Text('Mot de passe oublié ?'),
                  onPressed: () async {
                    if (_emailCtrl.text.trim().isEmpty) {
                      _showSnack('Entre ton e-mail d’abord.');
                      return;
                    }
                    try {
                      await FirebaseAuth.instance
                          .sendPasswordResetEmail(email: _emailCtrl.text.trim());
                      if (mounted) _showSnack('E-mail de réinitialisation envoyé.');
                    } on FirebaseAuthException catch (e) {
                      if (mounted) {
                        _showSnack(
                          e.code == 'user-not-found'
                              ? 'Aucun compte inscrit avec cet e-mail.'
                              : (e.message ?? 'Impossible d’envoyer l’e-mail.'),
                        );
                      }
                    }
                  },
                ),
                TextButton(
                  child: const Text('Inscription'),
                  onPressed: () => Navigator.pushReplacementNamed(context, AppRouter.signup),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String label;
  final String assetPath;
  final Color? bg;
  final Color? fg;
  final VoidCallback onTap;

  const _SocialButton({
    required this.label,
    required this.assetPath,
    this.bg,
    this.fg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg ?? Theme.of(context).colorScheme.onSurface,
          side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        onPressed: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              assetPath,
              height: 18,
              errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported, size: 16),
            ),
            const SizedBox(width: 8),
            Text(label),
          ],
        ),
      ),
    );
  }
}
